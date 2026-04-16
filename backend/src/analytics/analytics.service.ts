import { BadRequestException, Injectable } from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { Model, Types } from 'mongoose';
import { BudgetType } from '../common/enums/budget-type.enum';
import { MoneyType } from '../common/enums/money-type.enum';
import {
  Transaction,
  TransactionDocument,
} from '../transactions/schemas/transaction.schema';
import { Budget, BudgetDocument } from '../budgets/schemas/budget.schema';
import { AnalyticsPeriodDto } from './dto/analytics-period.dto';
import { MonthlyAnalyticsDto } from './dto/monthly-analytics.dto';

export interface PeriodRange {
  startDate: Date;
  endDate: Date;
}

@Injectable()
export class AnalyticsService {
  constructor(
    @InjectModel(Transaction.name)
    private readonly transactionModel: Model<TransactionDocument>,
    @InjectModel(Budget.name)
    private readonly budgetModel: Model<BudgetDocument>,
  ) {}

  async summary(userId: string, dto: AnalyticsPeriodDto) {
    const period = this.resolvePeriod(dto);
    const totals = await this.aggregateTotals(
      userId,
      period.startDate,
      period.endDate,
    );

    const savingGoal = await this.budgetModel
      .aggregate<{
        targetTotal: number;
        activeGoals: number;
      }>([
        {
          $match: {
            userId: new Types.ObjectId(userId),
            type: BudgetType.SAVING,
            periodStart: { $lte: period.endDate },
            periodEnd: { $gte: period.startDate },
          },
        },
        {
          $group: {
            _id: null,
            targetTotal: { $sum: '$amount' },
            activeGoals: { $sum: 1 },
          },
        },
      ])
      .exec();

    const targetTotal = savingGoal[0]?.targetTotal ?? 0;
    const activeGoals = savingGoal[0]?.activeGoals ?? 0;
    const progressPercent =
      targetTotal === 0 ? 0 : (totals.netSaving / targetTotal) * 100;

    return {
      period,
      totals,
      savingGoals: {
        targetTotal,
        activeGoals,
        progressPercent: Number(progressPercent.toFixed(2)),
        isOnTrack: targetTotal === 0 ? true : totals.netSaving >= targetTotal,
      },
    };
  }

  async monthly(userId: string, dto: MonthlyAnalyticsDto) {
    const months = dto.months ?? 6;
    const now = new Date();
    const startDate = new Date(
      now.getFullYear(),
      now.getMonth() - months + 1,
      1,
    );
    const endDate = new Date(
      now.getFullYear(),
      now.getMonth() + 1,
      0,
      23,
      59,
      59,
      999,
    );

    const grouped = await this.transactionModel
      .aggregate<{
        year: number;
        month: number;
        income: number;
        expense: number;
      }>([
        {
          $match: {
            userId: new Types.ObjectId(userId),
            occurredAt: { $gte: startDate, $lte: endDate },
          },
        },
        {
          $group: {
            _id: {
              year: { $year: '$occurredAt' },
              month: { $month: '$occurredAt' },
            },
            income: {
              $sum: {
                $cond: [{ $eq: ['$type', MoneyType.INCOME] }, '$amount', 0],
              },
            },
            expense: {
              $sum: {
                $cond: [{ $eq: ['$type', MoneyType.EXPENSE] }, '$amount', 0],
              },
            },
          },
        },
        { $sort: { '_id.year': 1, '_id.month': 1 } },
      ])
      .exec();

    const groupedMap = new Map<string, { income: number; expense: number }>();

    for (const item of grouped) {
      const key = `${item.year}-${item.month}`;
      groupedMap.set(key, {
        income: item.income,
        expense: item.expense,
      });
    }

    const items: Array<{
      year: number;
      month: number;
      income: number;
      expense: number;
      netSaving: number;
    }> = [];

    for (let i = months - 1; i >= 0; i -= 1) {
      const cursor = new Date(now.getFullYear(), now.getMonth() - i, 1);
      const year = cursor.getFullYear();
      const month = cursor.getMonth() + 1;
      const key = `${year}-${month}`;
      const stat = groupedMap.get(key);
      const income = stat?.income ?? 0;
      const expense = stat?.expense ?? 0;

      items.push({
        year,
        month,
        income,
        expense,
        netSaving: Number((income - expense).toFixed(2)),
      });
    }

    return {
      months,
      period: { startDate, endDate },
      items,
    };
  }

  async savingProgress(userId: string, dto: AnalyticsPeriodDto) {
    const period = this.resolvePeriod(dto);
    const budgets = await this.budgetModel
      .find({
        userId: new Types.ObjectId(userId),
        type: BudgetType.SAVING,
        periodStart: { $lte: period.endDate },
        periodEnd: { $gte: period.startDate },
      })
      .sort({ periodStart: -1 })
      .exec();

    const items = await Promise.all(
      budgets.map(async (budget) => {
        const totals = await this.aggregateTotals(
          userId,
          budget.periodStart,
          budget.periodEnd,
        );

        const remainingTarget = budget.amount - totals.netSaving;
        const progressPercent =
          budget.amount === 0 ? 0 : (totals.netSaving / budget.amount) * 100;

        return {
          budgetId: String(budget._id),
          name: budget.name,
          targetAmount: budget.amount,
          periodStart: budget.periodStart,
          periodEnd: budget.periodEnd,
          totalIncome: totals.totalIncome,
          totalExpense: totals.totalExpense,
          netSaved: totals.netSaving,
          remainingTarget: Number(remainingTarget.toFixed(2)),
          progressPercent: Number(progressPercent.toFixed(2)),
          isAchieved: totals.netSaving >= budget.amount,
        };
      }),
    );

    return {
      period,
      totalGoals: items.length,
      items,
    };
  }

  private resolvePeriod(dto: AnalyticsPeriodDto): PeriodRange {
    const now = new Date();
    const startDate = dto.startDate
      ? new Date(dto.startDate)
      : new Date(now.getFullYear(), now.getMonth(), 1);
    const endDate = dto.endDate ? new Date(dto.endDate) : now;

    if (startDate > endDate) {
      throw new BadRequestException('startDate must be before endDate.');
    }

    return {
      startDate,
      endDate,
    };
  }

  private async aggregateTotals(
    userId: string,
    startDate: Date,
    endDate: Date,
  ) {
    const stats = await this.transactionModel
      .aggregate<{
        totalIncome: number;
        totalExpense: number;
        transactionCount: number;
      }>([
        {
          $match: {
            userId: new Types.ObjectId(userId),
            occurredAt: { $gte: startDate, $lte: endDate },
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
            transactionCount: { $sum: 1 },
          },
        },
      ])
      .exec();

    const totalIncome = stats[0]?.totalIncome ?? 0;
    const totalExpense = stats[0]?.totalExpense ?? 0;

    return {
      totalIncome,
      totalExpense,
      netSaving: Number((totalIncome - totalExpense).toFixed(2)),
      transactionCount: stats[0]?.transactionCount ?? 0,
    };
  }
}
