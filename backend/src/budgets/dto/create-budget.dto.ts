import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsDateString,
  IsEnum,
  IsMongoId,
  IsNumber,
  IsOptional,
  IsString,
  Min,
  MinLength,
} from 'class-validator';
import { BudgetType } from '../../common/enums/budget-type.enum';

export class CreateBudgetDto {
  @ApiPropertyOptional({ enum: BudgetType, example: BudgetType.EXPENSE })
  @IsOptional()
  @IsEnum(BudgetType)
  type?: BudgetType;

  @ApiProperty({ example: 'April Groceries' })
  @IsString()
  @MinLength(2)
  name!: string;

  @ApiProperty({ example: 12000 })
  @IsNumber()
  @Min(0)
  amount!: number;

  @ApiProperty({ required: false, example: '67d1ba5a3398cc5af4d4fce0' })
  @IsOptional()
  @IsMongoId()
  categoryId?: string;

  @ApiProperty({ example: '2026-04-01T00:00:00.000Z' })
  @IsDateString()
  periodStart!: string;

  @ApiProperty({ example: '2026-04-30T23:59:59.999Z' })
  @IsDateString()
  periodEnd!: string;
}
