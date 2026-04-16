import { Prop, Schema, SchemaFactory } from '@nestjs/mongoose';
import { HydratedDocument, Types } from 'mongoose';
import { MoneyType } from '../../common/enums/money-type.enum';

export type CategoryDocument = HydratedDocument<Category>;

@Schema({ timestamps: true, versionKey: false })
export class Category {
  @Prop({ type: Types.ObjectId, ref: 'User', required: true, index: true })
  userId!: Types.ObjectId;

  @Prop({ required: true, trim: true, minlength: 2 })
  name!: string;

  @Prop({ required: true, type: String, enum: Object.values(MoneyType) })
  type!: MoneyType;

  @Prop({ trim: true })
  icon?: string;

  @Prop({ trim: true })
  color?: string;

  @Prop({ default: false })
  isDefault!: boolean;

  createdAt!: Date;
  updatedAt!: Date;
}

export const CategorySchema = SchemaFactory.createForClass(Category);
CategorySchema.index({ userId: 1, name: 1, type: 1 }, { unique: true });
