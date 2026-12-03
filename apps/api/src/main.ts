import 'reflect-metadata';
import { ValidationPipe } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger';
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
  app.enableCors();

  const swagger = new DocumentBuilder()
    .setTitle('JASP API')
    .setDescription(
      'Joint And Shared Payments — NestJS REST API. Currency INR. Phase 1 partners: Jayan and Shinoj (equal super-admins). Register with Gmail + password + PIN; app login is PIN (Gmail if needed). Personal expenses stay owner-only even for super-admin. OTP skipped. Google Sign-In is stubbed.',
    )
    .setVersion('0.2.0')
    .addBearerAuth()
    .build();
  const document = SwaggerModule.createDocument(app, swagger);
  SwaggerModule.setup('docs', app, document, { useGlobalPrefix: true });

  const port = Number(process.env.PORT ?? 3000);
  await app.listen(port);
}

bootstrap();
