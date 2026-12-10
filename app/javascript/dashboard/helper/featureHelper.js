import helpUrls from '../../../../config/feature_help_urls.yml';

import { isEnterpriseLinkHidden } from './enterpriseLinks';

export function getHelpUrlForFeature(featureName) {
  if (isEnterpriseLinkHidden(featureName)) return undefined;
  return helpUrls[featureName];
}
