import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { Model, Types } from 'mongoose';
import { BudgetType } from '../common/enums/budget-type.enum';
import { MoneyType } from '../common/enums/money-type.enum';
import {
  Transaction,
  TransactionDocument,
} from '../transactions/schemas/transaction.schema';
import { CreateBudgetDto } from './dto/create-budget.dto';
import { ListBudgetsDto } from './dto/list-budgets.dto';
import { UpdateBudgetDto } from './dto/update-budget.dto';
import { Budget, BudgetDocument } from './schemas/budget.schema';

@Injectable()
export class BudgetsService {
  constructor(
    @InjectModel(Budget.name)
    private readonly budgetModel: Model<BudgetDocument>,
    @InjectModel(Transaction.name)
    private readonly transactionModel: Model<TransactionDocument>,
  ) {}

  async create(userId: string, dto: CreateBudgetDto): Promise<Budget> {
    const type = dto.type ?? BudgetType.EXPENSE;
    const periodStart = new Date(dto.periodStart);
    const periodEnd = new Date(dto.periodEnd);

    if (periodStart > periodEnd) {
      throw new BadRequestException('periodStart must be before periodEnd.');
    }

    if (type === BudgetType.SAVING && dto.categoryId) {
      throw new BadRequestException(
        'Saving goals cannot be limited to a category.',
      );
    }

    return this.budgetModel.create({
      userId: new Types.ObjectId(userId),
      type,
      name: dto.name.trim(),
      amount: dto.amount,
      categoryId: dto.categoryId
        ? new Types.ObjectId(dto.categoryId)
        : undefined,
      periodStart,
      periodEnd,
    });
  }

  async findAll(userId: string, query: ListBudgetsDto): Promise<Budget[]> {
    const filter: Record<string, unknown> = {
      userId: new Types.ObjectId(userId),
    };

    if (query.type) {
      filter.type = query.type;
    }

    return this.budgetModel.find(filter).sort({ periodStart: -1 }).exec();
  }

  async findOne(userId: string, id: string): Promise<Budget> {
    const budget = await this.budgetModel
      .findOne({ _id: id, userId: new Types.ObjectId(userId) })
      .exec();

    if (!budget) {
      throw new NotFoundException('Budget not found.');
    }

    return budget;
  }

  async update(
    userId: string,
    id: string,
    dto: UpdateBudgetDto,
  ): Promise<Budget> {
    const current = await this.findOne(userId, id);

    const nextType = dto.type ?? current.type;
    const nextPeriodStart = dto.periodStart
      ? new Date(dto.periodStart)
      : current.periodStart;
    const nextPeriodEnd = dto.periodEnd
      ? new Date(dto.periodEnd)
      : current.periodEnd;
    const nextCategoryId =
      dto.categoryId !== undefined
        ? dto.categoryId
        : nextType === BudgetType.SAVING
          ? undefined
          : current.categoryId?.toString();

    if (nextType === BudgetType.SAVING && nextCategoryId) {
      throw new BadRequestException(
        'Saving goals cannot be limited to a category.',
      );
    }

    if (nextPeriodStart > nextPeriodEnd) {
      throw new BadRequestException('periodStart must be before periodEnd.');
    }

    const updated = await this.budgetModel
      .findOneAndUpdate(
        { _id: id, userId: new Types.ObjectId(userId) },
        {
          ...(dto.type ? { type: dto.type } : {}),
          ...(dto.name ? { name: dto.name.trim() } : {}),
          ...(dto.amount !== undefined ? { amount: dto.amount } : {}),
          ...(dto.categoryId !== undefined
            ? {
                categoryId: dto.categoryId
                  ? new Types.ObjectId(dto.categoryId)
                  : undefined,
              }
            : {}),
          ...(dto.type === BudgetType.SAVING ? { categoryId: undefined } : {}),
          ...(dto.periodStart
            ? { periodStart: new Date(dto.periodStart) }
            : {}),
          ...(dto.periodEnd ? { periodEnd: new Date(dto.periodEnd) } : {}),
        },
        { new: true },
      )
      .exec();

    if (!updated) {
      throw new NotFoundException('Budget not found.');
    }

    return updated;
  }

  async remove(userId: string, id: string): Promise<{ message: string }> {
    const deleted = await this.budgetModel
      .findOneAndDelete({ _id: id, userId: new Types.ObjectId(userId) })
      .exec();

    if (!deleted) {
      throw new NotFoundException('Budget not found.');
    }

    return { message: 'Budget deleted.' };
  }

  async summary(userId: string, id: string) {
    const budget = await this.findOne(userId, id);

    const ownerId = new Types.ObjectId(userId);

    if (budget.type === BudgetType.SAVING) {
      const totals = await this.transactionModel
        .aggregate<{
          totalIncome: number;
          totalExpense: number;
        }>([
          {
            $match: {
              userId: ownerId,
              occurredAt: {
                $gte: budget.periodStart,
                $lte: budget.periodEnd,
              },
            },
          },
          {
            $group: {
              _id: null,
              totalIncome: {
                $sum: {
                  $cond: [{ $eq: ['$type', MoneyType.INCOME] }, '$amount', 0],
                },
              },
              totalExpense: {
                $sum: {
                  $cond: [{ $eq: ['$type', MoneyType.EXPENSE] }, '$amount', 0],
                },
              },
            },
          },
        ])
        .exec();

      const totalIncome = totals[0]?.totalIncome ?? 0;
      const totalExpense = totals[0]?.totalExpense ?? 0;
      const netSaved = totalIncome - totalExpense;
      const remainingTarget = budget.amount - netSaved;
      const progressPercent =
        budget.amount === 0 ? 0 : (netSaved / budget.amount) * 100;

      return {
        budget,
        mode: BudgetType.SAVING,
        totalIncome,
        totalExpense,
        netSaved: Number(netSaved.toFixed(2)),
        remainingTarget: Number(remainingTarget.toFixed(2)),
        progressPercent: Number(progressPercent.toFixed(2)),
        isAchieved: netSaved >= budget.amount,
      };
    }

    const match: Record<string, unknown> = {
      userId: ownerId,
      type: MoneyType.EXPENSE,
      occurredAt: {
        $gte: budget.periodStart,
        $lte: budget.periodEnd,
      },
    };

    if (budget.categoryId) {
      match.categoryId = budget.categoryId;
    }

    const result = await this.transactionModel
      .aggregate<{
        total: number;
      }>([
        { $match: match },
        { $group: { _id: null, total: { $sum: '$amount' } } },
      ])
      .exec();

    const spent = result[0]?.total ?? 0;
    const remaining = budget.amount - spent;
    const usagePercent =
      budget.amount === 0 ? 0 : (spent / budget.amount) * 100;

    return {
      budget,
      mode: BudgetType.EXPENSE,
      spent,
      remaining,
      usagePercent: Number(usagePercent.toFixed(2)),
      isExceeded: spent > budget.amount,
    };
  }
}
