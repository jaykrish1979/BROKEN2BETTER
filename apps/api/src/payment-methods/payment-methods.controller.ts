import { Body, Controller, Delete, Get, Param, ParseUUIDPipe, Post } from '@nestjs/common';
import { ApiBearerAuth, ApiProperty, ApiTags } from '@nestjs/swagger';
import { IsIn, IsString, MaxLength, MinLength } from 'class-validator';
import { CurrentUserId } from '../auth/current-user.decorator';
import { PAYMENT_KINDS, PaymentKind } from '../common/enums';
import { PaymentMethodsService } from './payment-methods.service';

class CreatePaymentMethodDto {
  @ApiProperty()
  @IsString()
  @MinLength(1)
  @MaxLength(80)
  name!: string;

  @ApiProperty({ enum: PAYMENT_KINDS })
  @IsIn([...PAYMENT_KINDS])
  kind!: PaymentKind;
}

@ApiTags('payment-methods')
@ApiBearerAuth()
@Controller('payment-methods')
export class PaymentMethodsController {
  constructor(private readonly methods: PaymentMethodsService) {}

  @Get()
  list(@CurrentUserId() userId: string) {
    return this.methods.list(userId);
  }

  @Post()
  create(@CurrentUserId() userId: string, @Body() dto: CreatePaymentMethodDto) {
    return this.methods.create(userId, dto.name, dto.kind);
  }

  @Delete(':id')
  remove(@CurrentUserId() userId: string, @Param('id', ParseUUIDPipe) id: string) {
    return this.methods.remove(userId, id);
  }
}
