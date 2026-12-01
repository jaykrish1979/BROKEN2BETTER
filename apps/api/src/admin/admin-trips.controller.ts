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
import { CurrentUserId } from '../auth/current-user.decorator';
import { SuperAdminGuard } from '../auth/super-admin.guard';
import { AddTripMemberDto, CreateTripDto, UpdateTripDto } from '../trips/dto';
import { TripsService } from '../trips/trips.service';

@ApiTags('admin-trips')
@ApiBearerAuth()
@UseGuards(SuperAdminGuard)
@Controller('admin/trips')
export class AdminTripsController {
  constructor(private readonly trips: TripsService) {}

  @Get()
  list() {
    return this.trips.adminList();
  }

  @Post()
  create(@CurrentUserId() adminId: string, @Body() dto: CreateTripDto) {
    return this.trips.adminCreate(adminId, dto);
  }

  @Get(':id')
  get(@Param('id', ParseUUIDPipe) id: string) {
    return this.trips.adminGet(id);
  }

  @Patch(':id')
  update(@Param('id', ParseUUIDPipe) id: string, @Body() dto: UpdateTripDto) {
    return this.trips.adminUpdate(id, dto);
  }

  @Delete(':id')
  remove(@CurrentUserId() adminId: string, @Param('id', ParseUUIDPipe) id: string) {
    return this.trips.adminRemove(adminId, id);
  }

  @Post(':id/members')
  addMember(@Param('id', ParseUUIDPipe) id: string, @Body() dto: AddTripMemberDto) {
    return this.trips.adminAddMember(id, dto.userId);
  }

  @Delete(':id/members/:memberId')
  removeMember(
    @Param('id', ParseUUIDPipe) id: string,
    @Param('memberId', ParseUUIDPipe) memberId: string,
  ) {
    return this.trips.adminRemoveMember(id, memberId);
  }
}
