import { BadRequestException } from '@nestjs/common';
import { SplitMethod } from '../common/enums';
import { inrToPaise, paiseToInr } from '../common/money';

export type SplitParticipantInput = {
  userId: string;
  percentage?: number;
  amountInr?: number | string;
  shares?: number;
};

export type SplitLine = {
  userId: string;
  shareAmountInr: string;
  percentage: string | null;
  shares: string | null;
};

export function calculateSplits(params: {
  amountInr: number | string;
  method: SplitMethod;
  participants: SplitParticipantInput[];
}): SplitLine[] {
  const unique = new Set(params.participants.map((p) => p.userId));
  if (unique.size !== params.participants.length) {
    throw new BadRequestException('Participants must be unique');
  }
  if (params.participants.length === 0) {
    throw new BadRequestException('At least one participant is required');
  }

  const totalPaise = inrToPaise(params.amountInr);
  if (totalPaise <= 0) {
    throw new BadRequestException('Amount must be greater than zero');
  }

  switch (params.method) {
    case 'equal':
      return equalSplit(params.participants, totalPaise);
    case 'percentage':
      return percentageSplit(params.participants, totalPaise);
    case 'custom':
      return customSplit(params.participants, totalPaise);
    case 'shares':
      return sharesSplit(params.participants, totalPaise);
    default:
      throw new BadRequestException(`Unknown split method: ${params.method}`);
  }
}

function equalSplit(participants: SplitParticipantInput[], totalPaise: number): SplitLine[] {
  const n = participants.length;
  const base = Math.floor(totalPaise / n);
  let remainder = totalPaise - base * n;
  const pct = 100 / n;
  return participants.map((p) => {
    const extra = remainder > 0 ? 1 : 0;
    if (remainder > 0) remainder -= 1;
    return {
      userId: p.userId,
      shareAmountInr: paiseToInr(base + extra),
      percentage: pct.toFixed(4),
      shares: '1',
    };
  });
}

function percentageSplit(
  participants: SplitParticipantInput[],
  totalPaise: number,
): SplitLine[] {
  const percents = participants.map((p) => {
    if (p.percentage == null || Number.isNaN(Number(p.percentage))) {
      throw new BadRequestException('percentage split needs percentage on every participant');
    }
    return Number(p.percentage);
  });
  const sum = percents.reduce((a, b) => a + b, 0);
  if (Math.abs(sum - 100) > 0.01) {
    throw new BadRequestException(`Percentages must sum to 100, got ${sum}`);
  }

  const lines: SplitLine[] = [];
  let allocated = 0;
  for (let i = 0; i < participants.length; i += 1) {
    const isLast = i === participants.length - 1;
    const paise = isLast
      ? totalPaise - allocated
      : Math.round((totalPaise * percents[i]) / 100);
    allocated += paise;
    lines.push({
      userId: participants[i].userId,
      shareAmountInr: paiseToInr(paise),
      percentage: percents[i].toFixed(4),
      shares: null,
    });
  }
  return lines;
}

function customSplit(
  participants: SplitParticipantInput[],
  totalPaise: number,
): SplitLine[] {
  const amounts = participants.map((p) => {
    if (p.amountInr == null) {
      throw new BadRequestException('custom split needs amountInr on every participant');
    }
    return inrToPaise(p.amountInr);
  });
  const sum = amounts.reduce((a, b) => a + b, 0);
  if (sum !== totalPaise) {
    throw new BadRequestException(
      `Custom amounts must sum to ${paiseToInr(totalPaise)}, got ${paiseToInr(sum)}`,
    );
  }
  return participants.map((p, i) => ({
    userId: p.userId,
    shareAmountInr: paiseToInr(amounts[i]),
    percentage: ((amounts[i] / totalPaise) * 100).toFixed(4),
    shares: null,
  }));
}

function sharesSplit(
  participants: SplitParticipantInput[],
  totalPaise: number,
): SplitLine[] {
  const shareCounts = participants.map((p) => {
    if (p.shares == null || p.shares <= 0) {
      throw new BadRequestException('shares split needs a positive shares value on every participant');
    }
    return p.shares;
  });
  const totalShares = shareCounts.reduce((a, b) => a + b, 0);
  const lines: SplitLine[] = [];
  let allocated = 0;
  for (let i = 0; i < participants.length; i += 1) {
    const isLast = i === participants.length - 1;
    const paise = isLast
      ? totalPaise - allocated
      : Math.floor((totalPaise * shareCounts[i]) / totalShares);
    allocated += paise;
    lines.push({
      userId: participants[i].userId,
      shareAmountInr: paiseToInr(paise),
      percentage: ((shareCounts[i] / totalShares) * 100).toFixed(4),
      shares: String(shareCounts[i]),
    });
  }
  return lines;
}
