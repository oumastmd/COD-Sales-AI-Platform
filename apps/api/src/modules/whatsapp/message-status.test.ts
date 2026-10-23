import { describe, expect, it } from 'vitest';
import { shouldApplyStatus } from './message-status.js';

describe('shouldApplyStatus', () => {
  it('moves forward: sent → delivered → read', () => {
    expect(shouldApplyStatus(null, 'sent')).toBe(true);
    expect(shouldApplyStatus('sent', 'delivered')).toBe(true);
    expect(shouldApplyStatus('delivered', 'read')).toBe(true);
    expect(shouldApplyStatus(null, 'read')).toBe(true);
  });
  it('never goes back or repeats', () => {
    expect(shouldApplyStatus('read', 'delivered')).toBe(false);
    expect(shouldApplyStatus('read', 'sent')).toBe(false);
    expect(shouldApplyStatus('delivered', 'sent')).toBe(false);
    expect(shouldApplyStatus('delivered', 'delivered')).toBe(false);
  });
  it('a failure counts only while the message is sent or unknown', () => {
    expect(shouldApplyStatus(null, 'failed')).toBe(true);
    expect(shouldApplyStatus('sent', 'failed')).toBe(true);
    expect(shouldApplyStatus('delivered', 'failed')).toBe(false);
    expect(shouldApplyStatus('read', 'failed')).toBe(false);
    expect(shouldApplyStatus('failed', 'failed')).toBe(false);
  });
  it('a delivery after a failure wins', () => {
    expect(shouldApplyStatus('failed', 'delivered')).toBe(true);
    expect(shouldApplyStatus('failed', 'read')).toBe(true);
    expect(shouldApplyStatus('failed', 'sent')).toBe(false);
  });
});
