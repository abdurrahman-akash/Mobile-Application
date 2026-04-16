import { ApiPropertyOptional } from '@nestjs/swagger';
import { IsInt, IsOptional, Max, Min } from 'class-validator';

export class MonthlyAnalyticsDto {
  @ApiPropertyOptional({
    example: 6,
    description: 'How many months to include',
  })
  @IsOptional()
  @IsInt()
  @Min(1)
  @Max(24)
  months?: number;
}
