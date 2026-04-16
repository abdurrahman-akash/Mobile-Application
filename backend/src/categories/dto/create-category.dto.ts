import { ApiProperty } from '@nestjs/swagger';
import { IsEnum, IsOptional, IsString, MinLength } from 'class-validator';
import { MoneyType } from '../../common/enums/money-type.enum';

export class CreateCategoryDto {
  @ApiProperty({ example: 'Groceries' })
  @IsString()
  @MinLength(2)
  name!: string;

  @ApiProperty({ enum: MoneyType, example: MoneyType.EXPENSE })
  @IsEnum(MoneyType)
  type!: MoneyType;

  @ApiProperty({ required: false, example: 'shopping-basket' })
  @IsOptional()
  @IsString()
  icon?: string;

  @ApiProperty({ required: false, example: '#1d4ed8' })
  @IsOptional()
  @IsString()
  color?: string;
}
