import { describe, expect, it } from 'vitest';
import { mergeSupportMessages, type SupportMessage } from '@/features/support/messages';

const message = (id: string, created_at: string): SupportMessage => ({
  id,
  sender_type: 'customer',
  body: id,
  created_at,
});

describe('mergeSupportMessages', () => {
  it('deduplicates realtime and send-response copies by message ID', () => {
    const sent = message('message-1', '2026-12-07T10:00:00.000Z');
    const duplicate = { ...sent };
    const next = message('message-2', '2026-12-07T10:01:00.000Z');

    expect(mergeSupportMessages([sent], [duplicate, next])).toEqual([sent, next]);
  });

  it('keeps messages in chronological order when realtime events arrive out of order', () => {
    const newer = message('message-2', '2026-12-07T10:01:00.000Z');
    const older = message('message-1', '2026-12-07T10:00:00.000Z');

    expect(mergeSupportMessages([newer], [older])).toEqual([older, newer]);
  });
});
