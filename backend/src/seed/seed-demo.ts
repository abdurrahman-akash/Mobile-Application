import { Logger } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { AppModule } from '../app.module';
import { SeedService } from './seed.service';

async function bootstrap() {
  const logger = new Logger('SeedDemoScript');
  const app = await NestFactory.createApplicationContext(AppModule);

  try {
    const replaceExisting = process.argv.includes('--replace');
    const seedService = app.get(SeedService);

    const result = await seedService.seedDemoData({ replaceExisting });
    logger.log(JSON.stringify(result, null, 2));
  } catch (error) {
    const message =
      error instanceof Error ? error.message : 'Unknown error while seeding.';
    logger.error(message);
    process.exitCode = 1;
  } finally {
    await app.close();
  }
}

void bootstrap();
