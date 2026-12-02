import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiTags } from '@nestjs/swagger';
import { SuperAdminGuard } from '../auth/super-admin.guard';
import { CategoriesService } from '../categories/categories.service';
import { PaymentMethodsService } from '../payment-methods/payment-methods.service';
import {
  AdminCategoryDto,
  AdminPatchCategoryDto,
  AdminPatchPaymentMethodDto,
  AdminPaymentMethodDto,
} from './admin.dto';

@ApiTags('admin-categories')
@ApiBearerAuth()
@UseGuards(SuperAdminGuard)
@Controller('admin/categories')
export class AdminCategoriesController {
  constructor(private readonly categories: CategoriesService) {}

  @Get()
  list() {
    return this.categories.listAll();
  }

  @Post()
  create(@Body() dto: AdminCategoryDto) {
    return this.categories.adminCreate(dto);
  }

  @Patch(':id')
  update(@Param('id', ParseUUIDPipe) id: string, @Body() dto: AdminPatchCategoryDto) {
    return this.categories.adminUpdate(id, dto);
  }

  @Delete(':id')
  remove(@Param('id', ParseUUIDPipe) id: string) {
    return this.categories.adminRemove(id);
  }
}

@ApiTags('admin-payment-methods')
@ApiBearerAuth()
@UseGuards(SuperAdminGuard)
@Controller('admin/payment-methods')
export class AdminPaymentMethodsController {
  constructor(private readonly methods: PaymentMethodsService) {}

  @Get()
  list() {
    return this.methods.listAll();
  }

  @Post()
  create(@Body() dto: AdminPaymentMethodDto) {
    return this.methods.adminCreate(dto);
  }

  @Patch(':id')
  update(@Param('id', ParseUUIDPipe) id: string, @Body() dto: AdminPatchPaymentMethodDto) {
    return this.methods.adminUpdate(id, dto);
  }

  @Delete(':id')
  remove(@Param('id', ParseUUIDPipe) id: string) {
    return this.methods.adminRemove(id);
  }
}
