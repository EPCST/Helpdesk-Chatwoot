import { INSTALLATION_TYPES } from 'dashboard/constants/installationTypes';

export function isEnterpriseLinkHidden(feature, installationTypes = []) {
  const hiddenFeatures = window.chatwootConfig?.hiddenEnterpriseFeatures;
  if (!hiddenFeatures) return false;

  return (
    hiddenFeatures.includes(feature) ||
    (installationTypes?.length > 0 &&
      !installationTypes.includes(INSTALLATION_TYPES.COMMUNITY))
  );
}
