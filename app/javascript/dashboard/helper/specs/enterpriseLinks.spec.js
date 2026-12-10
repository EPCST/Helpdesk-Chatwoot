import { isEnterpriseLinkHidden } from '../enterpriseLinks';
import { getHelpUrlForFeature } from '../featureHelper';
import { routeIsAccessibleFor } from '../routeHelpers';

describe('self-hosted Enterprise links', () => {
  const original = window.chatwootConfig;

  beforeEach(() => {
    window.chatwootConfig = {
      hiddenEnterpriseFeatures: ['saml', 'custom_roles', 'billing'],
    };
  });
  afterEach(() => {
    window.chatwootConfig = original;
  });

  it('hides premium and edition-specific destinations, including direct navigation', () => {
    expect(isEnterpriseLinkHidden('custom_roles')).toBe(true);
    expect(isEnterpriseLinkHidden(null, ['cloud', 'enterprise'])).toBe(true);
    expect(getHelpUrlForFeature('saml')).toBeUndefined();
    const meta = {
      permissions: ['administrator'],
      featureFlag: 'custom_roles',
    };
    expect(routeIsAccessibleFor({ meta }, ['administrator'])).toBe(false);
  });

  it('keeps Community help and routes and restores links when hiding is disabled', () => {
    expect(getHelpUrlForFeature('help_center')).toBeTruthy();
    expect(isEnterpriseLinkHidden('help_center')).toBe(false);
    delete window.chatwootConfig.hiddenEnterpriseFeatures;
    expect(getHelpUrlForFeature('saml')).toBeTruthy();
    expect(isEnterpriseLinkHidden('custom_roles', ['enterprise'])).toBe(false);
  });
});
