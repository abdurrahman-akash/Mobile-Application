import { Body, Controller, Get, Post, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { ConvertUsdBdtDto } from './dto/convert-usd-bdt.dto';
import { CurrencyService } from './currency.service';

@ApiTags('Currency')
@ApiBearerAuth()
@UseGuards(JwtAuthGuard)
@Controller('currency')
export class CurrencyController {
  constructor(private readonly currencyService: CurrencyService) {}

  @Get('usd-bdt-rate')
  @ApiOperation({
    summary: 'Get current USD to BDT exchange rate with cache fallback',
  })
  getUsdToBdtRate() {
    return this.currencyService.getUsdToBdtRate();
  }

  @Post('convert-usd-bdt')
  @ApiOperation({
    summary: 'Convert a USD amount to BDT using current exchange rate',
  })
  convertUsdToBdt(@Body() dto: ConvertUsdBdtDto) {
    return this.currencyService.convertUsdToBdt(dto.amountUsd);
  }
}
