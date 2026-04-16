import { Injectable } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';

interface RateSnapshot {
  rate: number;
  fetchedAt: Date;
}

@Injectable()
export class CurrencyService {
  private cache: RateSnapshot | null = null;

  constructor(private readonly configService: ConfigService) {}

  async getUsdToBdtRate() {
    const now = Date.now();
    const cacheTtlMs = Number(
      this.configService.get('CURRENCY_RATE_CACHE_MS') ?? 600_000,
    );
    const fallbackRate = Number(
      this.configService.get('USD_BDT_FALLBACK_RATE') ?? 110,
    );

    if (this.cache && now - this.cache.fetchedAt.getTime() < cacheTtlMs) {
      return {
        from: 'USD',
        to: 'BDT',
        rate: this.cache.rate,
        source: 'cache',
        fetchedAt: this.cache.fetchedAt,
        isStale: false,
      };
    }

    try {
      const rate = await this.fetchLiveUsdBdtRate();
      const fetchedAt = new Date();
      this.cache = { rate, fetchedAt };

      return {
        from: 'USD',
        to: 'BDT',
        rate,
        source: 'live',
        fetchedAt,
        isStale: false,
      };
    } catch {
      if (this.cache) {
        return {
          from: 'USD',
          to: 'BDT',
          rate: this.cache.rate,
          source: 'cache-stale',
          fetchedAt: this.cache.fetchedAt,
          isStale: true,
        };
      }

      return {
        from: 'USD',
        to: 'BDT',
        rate: fallbackRate,
        source: 'fallback',
        fetchedAt: new Date(),
        isStale: true,
      };
    }
  }

  async convertUsdToBdt(amountUsd: number) {
    const rateInfo = await this.getUsdToBdtRate();
    return {
      ...rateInfo,
      amountUsd,
      amountBdt: Number((amountUsd * rateInfo.rate).toFixed(2)),
    };
  }

  private async fetchLiveUsdBdtRate(): Promise<number> {
    const endpoint =
      this.configService.get<string>('USD_BDT_RATE_URL') ??
      'https://open.er-api.com/v6/latest/USD';
    const timeoutMs = Number(
      this.configService.get('CURRENCY_RATE_TIMEOUT_MS') ?? 4000,
    );

    const controller = new AbortController();
    const timer = setTimeout(() => controller.abort(), timeoutMs);

    try {
      const response = await fetch(endpoint, {
        method: 'GET',
        signal: controller.signal,
        headers: {
          Accept: 'application/json',
        },
      });

      if (!response.ok) {
        throw new Error('Unable to fetch rate.');
      }

      const payload = (await response.json()) as {
        rates?: Record<string, number>;
      };

      const rate = payload.rates?.BDT;
      if (!rate || !Number.isFinite(rate) || rate <= 0) {
        throw new Error('Invalid rate payload.');
      }

      return rate;
    } finally {
      clearTimeout(timer);
    }
  }
}
