import { Controller, Get, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { CurrentUser } from '../common/decorators/current-user.decorator';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import type { AuthenticatedUser } from '../common/interfaces/authenticated-user.interface';
import { AnalyticsService } from './analytics.service';
import { AnalyticsPeriodDto } from './dto/analytics-period.dto';
import { MonthlyAnalyticsDto } from './dto/monthly-analytics.dto';

@ApiTags('Analytics')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('analytics')
export class AnalyticsController {
  constructor(private readonly analyticsService: AnalyticsService) {}

  @Get('summary')
  @ApiOperation({
    summary: 'Get income, expense, and saving summary for a period',
  })
  summary(
    @CurrentUser() user: AuthenticatedUser,
    @Query() dto: AnalyticsPeriodDto,
  ) {
    return this.analyticsService.summary(user.userId, dto);
  }

  @Get('monthly')
  @ApiOperation({
    summary: 'Get monthly income, expense, and net saving trend',
  })
  monthly(
    @CurrentUser() user: AuthenticatedUser,
    @Query() dto: MonthlyAnalyticsDto,
  ) {
    return this.analyticsService.monthly(user.userId, dto);
  }

  @Get('saving-progress')
  @ApiOperation({ summary: 'Get saving goal progress details' })
  savingProgress(
    @CurrentUser() user: AuthenticatedUser,
    @Query() dto: AnalyticsPeriodDto,
  ) {
    return this.analyticsService.savingProgress(user.userId, dto);
  }
}
