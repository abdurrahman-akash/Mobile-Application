import { ApiPropertyOptional } from '@nestjs/swagger';
import { IsEnum, IsOptional } from 'class-validator';
import { BudgetType } from '../../common/enums/budget-type.enum';

export class ListBudgetsDto {
  @ApiPropertyOptional({ enum: BudgetType, example: BudgetType.EXPENSE })
  @IsOptional()
  @IsEnum(BudgetType)
  type?: BudgetType;
}
