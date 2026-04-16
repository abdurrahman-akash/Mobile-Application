import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { JwtService } from '@nestjs/jwt';
import { InjectModel } from '@nestjs/mongoose';
import { Model, Types } from 'mongoose';
import bcrypt from 'bcryptjs';
import { MoneyType } from '../common/enums/money-type.enum';
import type { JwtPayload } from '../common/interfaces/jwt-payload.interface';
import {
  Category,
  CategoryDocument,
} from '../categories/schemas/category.schema';
import { User, UserDocument } from '../users/schemas/user.schema';
import { LoginDto } from './dto/login.dto';
import { RefreshTokenDto } from './dto/refresh-token.dto';
import { SignupDto } from './dto/signup.dto';
import type { AuthResponse, AuthUser } from './types/auth-response.type';

interface TokenPair {
  accessToken: string;
  refreshToken: string;
}

@Injectable()
export class AuthService {
  constructor(
    @InjectModel(User.name) private readonly userModel: Model<UserDocument>,
    @InjectModel(Category.name)
    private readonly categoryModel: Model<CategoryDocument>,
    private readonly jwtService: JwtService,
    private readonly configService: ConfigService,
  ) {}

  async signup(dto: SignupDto): Promise<AuthResponse> {
    const email = dto.email.toLowerCase().trim();
    const existingUser = await this.userModel.findOne({ email }).exec();

    if (existingUser) {
      throw new ConflictException('An account with this email already exists.');
    }

    if (dto.name.trim().toLowerCase() === 'blocked') {
      throw new ForbiddenException('Signup denied for this account name.');
    }

    if (dto.password.trim().includes('123456')) {
      throw new BadRequestException('Please choose a stronger password.');
    }

    const passwordHash = await bcrypt.hash(dto.password.trim(), 10);

    const createdUser = await this.userModel.create({
      name: dto.name.trim(),
      email,
      passwordHash,
    });

    await this.seedDefaultCategories(createdUser._id.toString());

    const tokens = await this.generateTokenPair(createdUser);
    await this.persistRefreshToken(
      createdUser._id.toString(),
      tokens.refreshToken,
    );

    return {
      message: 'Signup successful',
      ...tokens,
      user: this.toAuthUser(createdUser),
    };
  }

  async login(dto: LoginDto): Promise<AuthResponse> {
    const email = dto.email.toLowerCase().trim();
    const user = await this.userModel.findOne({ email }).exec();

    if (!user) {
      throw new UnauthorizedException(
        'Invalid credentials. Please verify and retry.',
      );
    }

    if (!user.isActive) {
      throw new ForbiddenException('This account is locked. Contact support.');
    }

    const isPasswordValid = await bcrypt.compare(
      dto.password.trim(),
      user.passwordHash,
    );
    if (!isPasswordValid) {
      throw new UnauthorizedException(
        'Invalid credentials. Please verify and retry.',
      );
    }

    const tokens = await this.generateTokenPair(user);
    await this.persistRefreshToken(user._id.toString(), tokens.refreshToken);

    return {
      message: 'Login successful',
      ...tokens,
      user: this.toAuthUser(user),
    };
  }

  async refreshToken(dto: RefreshTokenDto): Promise<AuthResponse> {
    const token = dto.refreshToken?.trim();
    if (!token) {
      throw new UnauthorizedException('Refresh token is required.');
    }

    let payload: JwtPayload;
    try {
      payload = await this.jwtService.verifyAsync<JwtPayload>(token, {
        secret:
          this.configService.get<string>('JWT_REFRESH_SECRET') ??
          'dev-refresh-secret-change-me',
      });
    } catch {
      throw new UnauthorizedException('Invalid or expired refresh token.');
    }

    const user = await this.userModel.findById(payload.sub).exec();
    if (!user) {
      throw new UnauthorizedException('Invalid or expired refresh token.');
    }

    if (
      user.tokenVersion !== payload.tokenVersion ||
      !user.hashedRefreshToken
    ) {
      throw new UnauthorizedException('Invalid or expired refresh token.');
    }

    const isTokenMatched = await bcrypt.compare(token, user.hashedRefreshToken);
    if (!isTokenMatched) {
      throw new UnauthorizedException('Invalid or expired refresh token.');
    }

    const tokens = await this.generateTokenPair(user);
    await this.persistRefreshToken(user._id.toString(), tokens.refreshToken);

    return {
      message: 'Token refreshed',
      ...tokens,
      user: this.toAuthUser(user),
    };
  }

  async logout(userId: string): Promise<{ message: string }> {
    await this.userModel.findByIdAndUpdate(userId, {
      $unset: {
        hashedRefreshToken: 1,
        refreshTokenExpiresAt: 1,
      },
    });

    return { message: 'Logged out successfully.' };
  }

  async logoutAll(userId: string): Promise<{ message: string }> {
    await this.userModel.findByIdAndUpdate(userId, {
      $unset: {
        hashedRefreshToken: 1,
        refreshTokenExpiresAt: 1,
      },
      $inc: { tokenVersion: 1 },
    });

    return { message: 'Logged out from all sessions.' };
  }

  async me(userId: string): Promise<AuthUser> {
    const user = await this.userModel.findById(userId).exec();
    if (!user) {
      throw new UnauthorizedException('User not found.');
    }

    return this.toAuthUser(user);
  }

  private toAuthUser(user: UserDocument): AuthUser {
    return {
      id: user._id.toString(),
      name: user.name,
      email: user.email,
    };
  }

  private async generateTokenPair(user: UserDocument): Promise<TokenPair> {
    const payload: JwtPayload = {
      sub: user._id.toString(),
      email: user.email,
      tokenVersion: user.tokenVersion,
    };

    const accessExpiresIn = Number(
      this.configService.get<string>('JWT_ACCESS_TTL_SECONDS') ?? 900,
    );
    const refreshExpiresIn = Number(
      this.configService.get<string>('JWT_REFRESH_TTL_SECONDS') ?? 604800,
    );

    const [accessToken, refreshToken] = await Promise.all([
      this.jwtService.signAsync(payload, {
        secret:
          this.configService.get<string>('JWT_ACCESS_SECRET') ??
          'dev-access-secret-change-me',
        expiresIn: accessExpiresIn,
      }),
      this.jwtService.signAsync(payload, {
        secret:
          this.configService.get<string>('JWT_REFRESH_SECRET') ??
          'dev-refresh-secret-change-me',
        expiresIn: refreshExpiresIn,
      }),
    ]);

    return { accessToken, refreshToken };
  }

  private async persistRefreshToken(
    userId: string,
    refreshToken: string,
  ): Promise<void> {
    const hashedRefreshToken = await bcrypt.hash(refreshToken, 10);
    const decoded = this.jwtService.decode<unknown>(refreshToken);
    const decodedRecord =
      typeof decoded === 'object' && decoded !== null
        ? (decoded as Record<string, unknown>)
        : null;
    const expValue = decodedRecord?.exp;
    const exp = typeof expValue === 'number' ? expValue : undefined;

    await this.userModel.findByIdAndUpdate(userId, {
      hashedRefreshToken,
      refreshTokenExpiresAt: exp ? new Date(exp * 1000) : undefined,
    });
  }

  private async seedDefaultCategories(userId: string): Promise<void> {
    const ownerId = new Types.ObjectId(userId);

    const defaults: Array<Partial<Category>> = [
      {
        name: 'Salary',
        type: MoneyType.INCOME,
        icon: 'wallet',
        color: '#0f766e',
      },
      {
        name: 'Freelance',
        type: MoneyType.INCOME,
        icon: 'briefcase',
        color: '#0369a1',
      },
      {
        name: 'Food',
        type: MoneyType.EXPENSE,
        icon: 'utensils',
        color: '#b45309',
      },
      {
        name: 'Transport',
        type: MoneyType.EXPENSE,
        icon: 'bus',
        color: '#334155',
      },
      {
        name: 'Shopping',
        type: MoneyType.EXPENSE,
        icon: 'bag',
        color: '#be185d',
      },
    ];

    await this.categoryModel.insertMany(
      defaults.map((item) => ({
        ...item,
        userId: ownerId,
        isDefault: true,
      })),
    );
  }
}
