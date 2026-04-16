import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { Model, Types } from 'mongoose';
import {
  Category,
  CategoryDocument,
} from '../categories/schemas/category.schema';
import { CreateTransactionDto } from './dto/create-transaction.dto';
import { ListTransactionsDto } from './dto/list-transactions.dto';
import { UpdateTransactionDto } from './dto/update-transaction.dto';
import { Transaction, TransactionDocument } from './schemas/transaction.schema';

@Injectable()
export class TransactionsService {
  constructor(
    @InjectModel(Transaction.name)
    private readonly transactionModel: Model<TransactionDocument>,
    @InjectModel(Category.name)
    private readonly categoryModel: Model<CategoryDocument>,
  ) {}

  async create(
    userId: string,
    dto: CreateTransactionDto,
  ): Promise<Transaction> {
    const category = await this.validateCategoryOwnership(
      userId,
      dto.categoryId,
    );

    if (category.type !== dto.type) {
      throw new BadRequestException(
        'Transaction type must match category type.',
      );
    }

    return this.transactionModel.create({
      userId: new Types.ObjectId(userId),
      categoryId: category._id,
      type: dto.type,
      amount: dto.amount,
      note: dto.note?.trim(),
      occurredAt: new Date(dto.occurredAt),
    });
  }

  async findAll(userId: string, query: ListTransactionsDto) {
    const ownerId = new Types.ObjectId(userId);
    const page = query.page ?? 1;
    const limit = query.limit ?? 20;
    const skip = (page - 1) * limit;

    const filter: Record<string, unknown> = {
      userId: ownerId,
    };

    if (query.type) {
      filter.type = query.type;
    }

    if (query.categoryId) {
      filter.categoryId = new Types.ObjectId(query.categoryId);
    }

    if (query.startDate || query.endDate) {
      const occurredAtFilter: {
        $gte?: Date;
        $lte?: Date;
      } = {};

      if (query.startDate) {
        occurredAtFilter.$gte = new Date(query.startDate);
      }
      if (query.endDate) {
        occurredAtFilter.$lte = new Date(query.endDate);
      }

      filter.occurredAt = occurredAtFilter;
    }

    const [items, total] = await Promise.all([
      this.transactionModel
        .find(filter)
        .sort({ occurredAt: -1 })
        .skip(skip)
        .limit(limit)
        .populate('categoryId', 'name type icon color')
        .exec(),
      this.transactionModel.countDocuments(filter).exec(),
    ]);

    return {
      items,
      pagination: {
        page,
        limit,
        total,
        totalPages: Math.ceil(total / limit),
      },
    };
  }

  async findOne(userId: string, id: string): Promise<Transaction> {
    const transaction = await this.transactionModel
      .findOne({ _id: id, userId: new Types.ObjectId(userId) })
      .populate('categoryId', 'name type icon color')
      .exec();

    if (!transaction) {
      throw new NotFoundException('Transaction not found.');
    }

    return transaction;
  }

  async update(
    userId: string,
    id: string,
    dto: UpdateTransactionDto,
  ): Promise<Transaction> {
    const current = await this.transactionModel
      .findOne({ _id: id, userId: new Types.ObjectId(userId) })
      .exec();

    if (!current) {
      throw new NotFoundException('Transaction not found.');
    }

    let categoryId = current.categoryId;
    let type = current.type;

    if (dto.categoryId) {
      const category = await this.validateCategoryOwnership(
        userId,
        dto.categoryId,
      );
      categoryId = category._id;
      type = dto.type ?? current.type;
      if (category.type !== type) {
        throw new BadRequestException(
          'Transaction type must match category type.',
        );
      }
    }

    if (dto.type && !dto.categoryId) {
      const category = await this.categoryModel
        .findById(current.categoryId)
        .exec();
      if (!category || category.type !== dto.type) {
        throw new BadRequestException(
          'Transaction type must match category type.',
        );
      }
      type = dto.type;
    }

    const updated = await this.transactionModel
      .findOneAndUpdate(
        { _id: id, userId: new Types.ObjectId(userId) },
        {
          ...(dto.amount !== undefined ? { amount: dto.amount } : {}),
          ...(dto.note !== undefined ? { note: dto.note.trim() } : {}),
          ...(dto.occurredAt ? { occurredAt: new Date(dto.occurredAt) } : {}),
          ...(dto.type ? { type } : {}),
          ...(dto.categoryId ? { categoryId } : {}),
        },
        { new: true },
      )
      .populate('categoryId', 'name type icon color')
      .exec();

    if (!updated) {
      throw new NotFoundException('Transaction not found.');
    }

    return updated;
  }

  async remove(userId: string, id: string): Promise<{ message: string }> {
    const result = await this.transactionModel
      .findOneAndDelete({ _id: id, userId: new Types.ObjectId(userId) })
      .exec();

    if (!result) {
      throw new NotFoundException('Transaction not found.');
    }

    return { message: 'Transaction deleted.' };
  }

  private async validateCategoryOwnership(
    userId: string,
    categoryId: string,
  ): Promise<CategoryDocument> {
    if (!Types.ObjectId.isValid(categoryId)) {
      throw new BadRequestException('Invalid category id.');
    }

    const category = await this.categoryModel
      .findOne({ _id: categoryId, userId: new Types.ObjectId(userId) })
      .exec();

    if (!category) {
      throw new BadRequestException('Category does not exist for this user.');
    }

    return category;
  }
}
