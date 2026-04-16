import { ApiProperty } from '@nestjs/swagger';
import {
  IsDateString,
  IsEnum,
  IsMongoId,
  IsNumber,
  IsOptional,
  IsString,
  Min,
} from 'class-validator';
import { MoneyType } from '../../common/enums/money-type.enum';

export class CreateTransactionDto {
  @ApiProperty({ enum: MoneyType, example: MoneyType.EXPENSE })
  @IsEnum(MoneyType)
  type!: MoneyType;

  @ApiProperty({ example: 540.5 })
  @IsNumber()
  @Min(0)
  amount!: number;

  @ApiProperty({ example: '67d1ba5a3398cc5af4d4fce0' })
  @IsMongoId()
  categoryId!: string;

  @ApiProperty({ example: '2026-04-14T08:00:00.000Z' })
  @IsDateString()
  occurredAt!: string;

  @ApiProperty({ required: false, example: 'Grocery run' })
  @IsOptional()
  @IsString()
  note?: string;
}
