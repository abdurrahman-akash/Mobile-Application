import { Prop, Schema, SchemaFactory } from '@nestjs/mongoose';
import { HydratedDocument, Types } from 'mongoose';
import { BudgetType } from '../../common/enums/budget-type.enum';

export type BudgetDocument = HydratedDocument<Budget>;

@Schema({ timestamps: true, versionKey: false })
export class Budget {
  @Prop({ type: Types.ObjectId, ref: 'User', required: true, index: true })
  userId!: Types.ObjectId;

  @Prop({ required: true, trim: true, minlength: 2 })
  name!: string;

  @Prop({
    required: true,
    type: String,
    enum: Object.values(BudgetType),
    default: BudgetType.EXPENSE,
    index: true,
  })
  type!: BudgetType;

  @Prop({ type: Types.ObjectId, ref: 'Category', index: true })
  categoryId?: Types.ObjectId;

  @Prop({ required: true, min: 0 })
  amount!: number;

  @Prop({ required: true, index: true })
  periodStart!: Date;

  @Prop({ required: true, index: true })
  periodEnd!: Date;

  createdAt!: Date;
  updatedAt!: Date;
}

export const BudgetSchema = SchemaFactory.createForClass(Budget);
BudgetSchema.index({ userId: 1, periodStart: 1, periodEnd: 1 });
BudgetSchema.index({ userId: 1, type: 1, periodStart: -1 });
