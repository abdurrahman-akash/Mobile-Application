import { ForbiddenException, Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { InjectModel } from '@nestjs/mongoose';
import bcrypt from 'bcryptjs';
import { Model, Types } from 'mongoose';
import { Budget, BudgetDocument } from '../budgets/schemas/budget.schema';
import { BudgetType } from '../common/enums/budget-type.enum';
import {
  Category,
  CategoryDocument,
} from '../categories/schemas/category.schema';
import { MoneyType } from '../common/enums/money-type.enum';
import {
  Transaction,
  TransactionDocument,
} from '../transactions/schemas/transaction.schema';
import { User, UserDocument } from '../users/schemas/user.schema';

interface SeedDemoOptions {
  replaceExisting?: boolean;
  enforceSafetyChecks?: boolean;
}

interface SeedCategorySeed {
  key: string;
  name: string;
  type: MoneyType;
  icon: string;
  color: string;
}

interface SeedTransactionSeed {
  categoryKey: string;
  type: MoneyType;
  amount: number;
  note: string;
  daysAgo: number;
}

interface SeedBudgetSeed {
  name: string;
  type: BudgetType;
  amount: number;
  categoryKey?: string;
}

@Injectable()
export class SeedService {
  private readonly logger = new Logger(SeedService.name);

  constructor(
    @InjectModel(User.name)
    private readonly userModel: Model<UserDocument>,
    @InjectModel(Category.name)
    private readonly categoryModel: Model<CategoryDocument>,
    @InjectModel(Transaction.name)
    private readonly transactionModel: Model<TransactionDocument>,
    @InjectModel(Budget.name)
    private readonly budgetModel: Model<BudgetDocument>,
    private readonly configService: ConfigService,
  ) {}

  async seedDemoData(options: SeedDemoOptions = {}) {
    const { replaceExisting = false, enforceSafetyChecks = true } = options;

    if (enforceSafetyChecks) {
      this.ensureAllowed();
    }

    const demoName =
      this.configService.get<string>('DEMO_USER_NAME')?.trim() ||
      'Abdur Rahman Akash';
    const demoEmail =
      this.configService.get<string>('DEMO_USER_EMAIL')?.trim().toLowerCase() ||
      'akash@gmail.com';
    const demoPassword =
      this.configService.get<string>('DEMO_USER_PASSWORD')?.trim() || '123456';

    const user = await this.upsertDemoUser({
      name: demoName,
      email: demoEmail,
      password: demoPassword,
      replaceExisting,
    });

    const ownerId = user._id;

    if (replaceExisting) {
      await Promise.all([
        this.transactionModel.deleteMany({ userId: ownerId }).exec(),
        this.budgetModel.deleteMany({ userId: ownerId }).exec(),
        this.categoryModel.deleteMany({ userId: ownerId }).exec(),
      ]);
    }

    const categories = await this.seedCategories(ownerId);
    const transactionCount = await this.seedTransactions(
      ownerId,
      categories,
      replaceExisting,
    );
    const budgetCount = await this.seedBudgets(ownerId, categories);

    this.logger.log(`Demo seed completed for ${demoEmail}`);

    return {
      message: 'Demo data seeded successfully.',
      user: {
        id: ownerId.toString(),
        name: user.name,
        email: user.email,
      },
      replaceExisting,
      counts: {
        categories: categories.size,
        transactions: transactionCount,
        budgets: budgetCount,
      },
    };
  }

  private ensureAllowed(): void {
    const nodeEnv =
      this.configService.get<string>('NODE_ENV')?.trim().toLowerCase() ||
      'development';
    const allowDemoSeed =
      this.configService.get<string>('ALLOW_DEMO_SEED') === 'true';

    if (nodeEnv === 'production') {
      throw new ForbiddenException('Demo seeding is disabled in production.');
    }

    if (!allowDemoSeed) {
      throw new ForbiddenException(
        'Demo seeding is disabled. Set ALLOW_DEMO_SEED=true to enable it.',
      );
    }
  }

  private async upsertDemoUser(input: {
    name: string;
    email: string;
    password: string;
    replaceExisting: boolean;
  }): Promise<UserDocument> {
    const passwordHash = await bcrypt.hash(input.password, 10);

    const existing = await this.userModel
      .findOne({ email: input.email })
      .exec();

    if (!existing) {
      return this.userModel.create({
        name: input.name,
        email: input.email,
        passwordHash,
        tokenVersion: 0,
        isActive: true,
      });
    }

    if (!input.replaceExisting) {
      return existing;
    }

    const updated = await this.userModel
      .findByIdAndUpdate(
        existing._id,
        {
          name: input.name,
          passwordHash,
          isActive: true,
          tokenVersion: 0,
          $unset: {
            hashedRefreshToken: 1,
            refreshTokenExpiresAt: 1,
          },
        },
        { returnDocument: 'after' },
      )
      .exec();

    return updated ?? existing;
  }

  private async seedCategories(
    ownerId: Types.ObjectId,
  ): Promise<Map<string, CategoryDocument>> {
    const defaults: SeedCategorySeed[] = [
      {
        key: 'salary',
        name: 'Salary',
        type: MoneyType.INCOME,
        icon: 'wallet',
        color: '#0f766e',
      },
      {
        key: 'freelance',
        name: 'Freelance',
        type: MoneyType.INCOME,
        icon: 'briefcase',
        color: '#0369a1',
      },
      {
        key: 'food',
        name: 'Food',
        type: MoneyType.EXPENSE,
        icon: 'utensils',
        color: '#b45309',
      },
      {
        key: 'transport',
        name: 'Transport',
        type: MoneyType.EXPENSE,
        icon: 'bus',
        color: '#334155',
      },
      {
        key: 'shopping',
        name: 'Shopping',
        type: MoneyType.EXPENSE,
        icon: 'bag',
        color: '#be185d',
      },
      {
        key: 'utilities',
        name: 'Utilities',
        type: MoneyType.EXPENSE,
        icon: 'bolt',
        color: '#475569',
      },
    ];

    const categoryMap = new Map<string, CategoryDocument>();

    for (const item of defaults) {
      const category = await this.categoryModel
        .findOneAndUpdate(
          {
            userId: ownerId,
            name: item.name,
            type: item.type,
          },
          {
            userId: ownerId,
            name: item.name,
            type: item.type,
            icon: item.icon,
            color: item.color,
            isDefault: true,
          },
          {
            returnDocument: 'after',
            upsert: true,
            setDefaultsOnInsert: true,
          },
        )
        .exec();

      if (category) {
        categoryMap.set(item.key, category);
      }
    }

    return categoryMap;
  }

  private async seedTransactions(
    ownerId: Types.ObjectId,
    categories: Map<string, CategoryDocument>,
    replaceExisting: boolean,
  ): Promise<number> {
    if (!replaceExisting) {
      const existingDemoCount = await this.transactionModel
        .countDocuments({ userId: ownerId, note: { $regex: /^DEMO:/ } })
        .exec();

      if (existingDemoCount > 0) {
        return existingDemoCount;
      }
    }

    const transactionSeeds: SeedTransactionSeed[] = [
      {
        categoryKey: 'salary',
        type: MoneyType.INCOME,
        amount: 85000,
        note: 'DEMO: Monthly salary payout',
        daysAgo: 25,
      },
      {
        categoryKey: 'freelance',
        type: MoneyType.INCOME,
        amount: 18000,
        note: 'DEMO: Flutter client project payment',
        daysAgo: 15,
      },
      {
        categoryKey: 'food',
        type: MoneyType.EXPENSE,
        amount: 1450,
        note: 'DEMO: Supermarket groceries',
        daysAgo: 7,
      },
      {
        categoryKey: 'transport',
        type: MoneyType.EXPENSE,
        amount: 650,
        note: 'DEMO: Ride sharing commute',
        daysAgo: 5,
      },
      {
        categoryKey: 'shopping',
        type: MoneyType.EXPENSE,
        amount: 3200,
        note: 'DEMO: Home essentials',
        daysAgo: 3,
      },
      {
        categoryKey: 'utilities',
        type: MoneyType.EXPENSE,
        amount: 2100,
        note: 'DEMO: Internet and utility bills',
        daysAgo: 1,
      },
    ];

    const records = transactionSeeds
      .map((item) => {
        const category = categories.get(item.categoryKey);
        if (!category || category.type !== item.type) {
          return null;
        }

        return {
          userId: ownerId,
          categoryId: category._id,
          type: item.type,
          amount: item.amount,
          note: item.note,
          occurredAt: this.daysAgo(item.daysAgo),
        };
      })
      .filter((item): item is NonNullable<typeof item> => item !== null);

    if (records.length === 0) {
      return 0;
    }

    const inserted = await this.transactionModel.insertMany(records);
    return inserted.length;
  }

  private async seedBudgets(
    ownerId: Types.ObjectId,
    categories: Map<string, CategoryDocument>,
  ): Promise<number> {
    const now = new Date();
    const periodStart = new Date(now.getFullYear(), now.getMonth(), 1);
    const periodEnd = new Date(
      now.getFullYear(),
      now.getMonth() + 1,
      0,
      23,
      59,
      59,
      999,
    );

    const budgetSeeds: SeedBudgetSeed[] = [
      {
        name: '[Demo] Food Budget',
        type: BudgetType.EXPENSE,
        amount: 15000,
        categoryKey: 'food',
      },
      {
        name: '[Demo] Transport Budget',
        type: BudgetType.EXPENSE,
        amount: 7000,
        categoryKey: 'transport',
      },
      {
        name: '[Demo] Monthly Expense Budget',
        type: BudgetType.EXPENSE,
        amount: 45000,
      },
    ];

    for (const item of budgetSeeds) {
      const categoryId = item.categoryKey
        ? categories.get(item.categoryKey)?._id
        : undefined;

      const filter: Record<string, unknown> = {
        userId: ownerId,
        name: item.name,
        type: item.type,
        periodStart,
        periodEnd,
      };

      if (categoryId) {
        filter.categoryId = categoryId;
      }

      await this.budgetModel
        .findOneAndUpdate(
          filter,
          {
            userId: ownerId,
            name: item.name,
            type: item.type,
            amount: item.amount,
            periodStart,
            periodEnd,
            categoryId,
          },
          {
            returnDocument: 'after',
            upsert: true,
            setDefaultsOnInsert: true,
          },
        )
        .exec();
    }

    return budgetSeeds.length;
  }

  private daysAgo(days: number): Date {
    const date = new Date();
    date.setDate(date.getDate() - days);
    return date;
  }
}
