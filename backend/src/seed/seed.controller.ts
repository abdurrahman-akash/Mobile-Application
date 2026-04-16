import { Controller, Post, Query } from '@nestjs/common';
import { ApiOperation, ApiQuery, ApiResponse, ApiTags } from '@nestjs/swagger';
import { SeedService } from './seed.service';

@ApiTags('Seed')
@Controller('seed')
export class SeedController {
  constructor(private readonly seedService: SeedService) {}

  @Post('demo')
  @ApiOperation({
    summary: 'Seed demo user with sample categories, transactions, and budgets',
  })
  @ApiQuery({
    name: 'replaceExisting',
    required: false,
    type: Boolean,
    description: 'Delete existing demo records before inserting fresh data.',
  })
  @ApiResponse({
    status: 201,
    description: 'Demo data seeded successfully.',
  })
  seedDemo(@Query('replaceExisting') replaceExisting?: string) {
    const normalized = (replaceExisting ?? '').trim().toLowerCase();
    const shouldReplace = ['1', 'true', 'yes'].includes(normalized);

    return this.seedService.seedDemoData({ replaceExisting: shouldReplace });
  }
}
