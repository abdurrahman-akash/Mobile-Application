import {
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { Model, Types } from 'mongoose';
import { CreateCategoryDto } from './dto/create-category.dto';
import { UpdateCategoryDto } from './dto/update-category.dto';
import { Category, CategoryDocument } from './schemas/category.schema';

@Injectable()
export class CategoriesService {
  constructor(
    @InjectModel(Category.name)
    private readonly categoryModel: Model<CategoryDocument>,
  ) {}

  async create(userId: string, dto: CreateCategoryDto): Promise<Category> {
    const ownerId = new Types.ObjectId(userId);

    const existing = await this.categoryModel
      .findOne({
        userId: ownerId,
        name: dto.name.trim(),
        type: dto.type,
      })
      .exec();

    if (existing) {
      throw new ConflictException('Category with this name already exists.');
    }

    return this.categoryModel.create({
      userId: ownerId,
      name: dto.name.trim(),
      type: dto.type,
      icon: dto.icon?.trim(),
      color: dto.color?.trim(),
    });
  }

  async findAll(userId: string): Promise<Category[]> {
    return this.categoryModel
      .find({ userId: new Types.ObjectId(userId) })
      .sort({ isDefault: -1, name: 1 })
      .exec();
  }

  async findOne(userId: string, id: string): Promise<Category> {
    const category = await this.categoryModel
      .findOne({ _id: id, userId: new Types.ObjectId(userId) })
      .exec();

    if (!category) {
      throw new NotFoundException('Category not found.');
    }

    return category;
  }

  async update(
    userId: string,
    id: string,
    dto: UpdateCategoryDto,
  ): Promise<Category> {
    const category = await this.categoryModel
      .findOneAndUpdate(
        { _id: id, userId: new Types.ObjectId(userId) },
        {
          ...(dto.name ? { name: dto.name.trim() } : {}),
          ...(dto.type ? { type: dto.type } : {}),
          ...(dto.icon !== undefined ? { icon: dto.icon.trim() } : {}),
          ...(dto.color !== undefined ? { color: dto.color.trim() } : {}),
        },
        { new: true },
      )
      .exec();

    if (!category) {
      throw new NotFoundException('Category not found.');
    }

    return category;
  }

  async remove(userId: string, id: string): Promise<{ message: string }> {
    const result = await this.categoryModel
      .findOneAndDelete({ _id: id, userId: new Types.ObjectId(userId) })
      .exec();

    if (!result) {
      throw new NotFoundException('Category not found.');
    }

    return { message: 'Category deleted.' };
  }
}
