import { Prop, Schema, SchemaFactory } from '@nestjs/mongoose';
import { HydratedDocument, Types } from 'mongoose';
import { MoneyType } from '../../common/enums/money-type.enum';

export type TransactionDocument = HydratedDocument<Transaction>;

@Schema({ timestamps: true, versionKey: false })
export class Transaction {
  @Prop({ type: Types.ObjectId, ref: 'User', required: true, index: true })
  userId!: Types.ObjectId;

  @Prop({ type: Types.ObjectId, ref: 'Category', required: true, index: true })
  categoryId!: Types.ObjectId;

  @Prop({ required: true, type: String, enum: Object.values(MoneyType) })
  type!: MoneyType;

  @Prop({ required: true, min: 0 })
  amount!: number;

  @Prop({ trim: true })
  note?: string;

  @Prop({ required: true, index: true })
  occurredAt!: Date;

  createdAt!: Date;
  updatedAt!: Date;
}

export const TransactionSchema = SchemaFactory.createForClass(Transaction);
TransactionSchema.index({ userId: 1, occurredAt: -1 });
TransactionSchema.index({ userId: 1, type: 1, occurredAt: -1 });
TransactionSchema.index({ userId: 1, categoryId: 1, occurredAt: -1 });
