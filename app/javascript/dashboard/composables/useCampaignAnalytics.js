import { isEnterpriseLinkHidden } from 'dashboard/helper/enterpriseLinks';
import { computed } from 'vue';
import { useConfig } from 'dashboard/composables/useConfig';
import { usePolicy } from 'dashboard/composables/usePolicy';
import { FEATURE_FLAGS } from 'dashboard/featureFlags';

export function useCampaignAnalytics() {
  const { isEnterprise } = useConfig();
  const { shouldShowPaywall, isFeatureFlagEnabled } = usePolicy();
  const showPaywall = computed(
    () =>
      !isEnterpriseLinkHidden(FEATURE_FLAGS.CAMPAIGN_ANALYTICS) &&
      shouldShowPaywall(FEATURE_FLAGS.CAMPAIGN_ANALYTICS)
  );
  const canViewAnalytics = computed(
    () =>
      !isEnterpriseLinkHidden(FEATURE_FLAGS.CAMPAIGN_ANALYTICS) &&
      isEnterprise &&
      isFeatureFlagEnabled(FEATURE_FLAGS.CAMPAIGN_ANALYTICS) &&
      !showPaywall.value
  );

  return { canViewAnalytics, showPaywall };
}
