import Settings from '../Settings.vue';

const computeWhatsappUnauthorized = context =>
  Settings.computed.whatsappUnauthorized.call(context);

describe('Inbox Settings', () => {
  it.each([
    ['microsoft', true],
    ['google', false],
    [null, true],
  ])(
    'configuration tab visibility for email provider %s is %s',
    (provider, visible) => {
      const tabs = Settings.computed.tabs.call({
        inbox: { provider },
        isAnEmailChannel: true,
        isAMicrosoftInbox: provider === 'microsoft',
        isFeatureEnabledonAccount: () => false,
        $t: key => key,
      });

      expect(tabs.some(tab => tab.key === 'configuration')).toBe(visible);
    }
  );

  it('shows WhatsApp reauthorization for embedded signup inboxes without checking account feature flags', () => {
    const isFeatureEnabledonAccount = vi.fn(() => false);

    const result = computeWhatsappUnauthorized({
      accountId: 1,
      isAWhatsAppCloudChannel: true,
      isEmbeddedSignupWhatsApp: true,
      isFeatureEnabledonAccount,
      isOnChatwootCloud: true,
      inbox: {
        reauthorization_required: true,
      },
    });

    expect(result).toBe(true);
    expect(isFeatureEnabledonAccount).not.toHaveBeenCalled();
  });

  it('does not show WhatsApp reauthorization for manual WhatsApp inboxes', () => {
    const result = computeWhatsappUnauthorized({
      isAWhatsAppCloudChannel: true,
      isEmbeddedSignupWhatsApp: false,
      inbox: {
        reauthorization_required: true,
      },
    });

    expect(result).toBe(false);
  });
});
