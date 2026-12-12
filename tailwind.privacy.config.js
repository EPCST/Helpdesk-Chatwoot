const base = require('./tailwind.config');

module.exports = {
  ...base,
  content: [
    './app/views/layouts/messenger_privacy.html.erb',
    './app/views/messenger_privacy/*.html.erb',
  ],
};
