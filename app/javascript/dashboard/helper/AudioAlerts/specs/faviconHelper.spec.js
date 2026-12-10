import { initFaviconSwitcher, showBadgeOnFavicon } from '../faviconHelper';

it('keeps the branded icon URL when showing and clearing an unread badge', () => {
  const favicon = document.createElement('link');
  favicon.className = 'favicon';
  favicon.href = '/favicon-32x32.png?v=eastwoods';
  document.head.append(favicon);
  initFaviconSwitcher();

  showBadgeOnFavicon();
  showBadgeOnFavicon();
  expect(favicon.getAttribute('href')).toMatch(
    /\/favicon-badge-32x32\.png\?v=eastwoods$/
  );

  vi.spyOn(document, 'visibilityState', 'get').mockReturnValue('visible');
  document.dispatchEvent(new Event('visibilitychange'));
  expect(favicon.getAttribute('href')).toMatch(
    /\/favicon-32x32\.png\?v=eastwoods$/
  );
  vi.restoreAllMocks();
  favicon.remove();
});
