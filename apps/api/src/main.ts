import 'reflect-metadata';
import { ValidationPipe } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { AppModule } from './app.module';

async function bootstrap() {
  const app = await NestFactory.create(AppModule);
  app.setGlobalPrefix('v1');
  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true,
      transform: true,
      forbidNonWhitelisted: false,
    }),
  );
  // Android emulator reaches host as 10.0.2.2. Tighten CORS when auth lands.
  app.enableCors();
  const port = Number(process.env.PORT ?? 3000);
  await app.listen(port);
}

bootstrap();
