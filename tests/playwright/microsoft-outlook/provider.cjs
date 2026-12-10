// Isolated Exchange fixture. Supply a test certificate covering both Microsoft hosts.
const fs = require('node:fs');
const https = require('node:https');
const tls = require('node:tls');

const tlsOptions = {
  cert: fs.readFileSync(process.env.MOCK_TLS_CERT),
  key: fs.readFileSync(process.env.MOCK_TLS_KEY),
};
const tenant = 'aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee';
const token = 'fixture-exchange-access';
const mailbox = 'support@example.test';

https
  .createServer(tlsOptions, (req, res) => {
    let body = '';
    req.on('data', chunk => {
      body += chunk;
    });
    req.on('end', () => {
      if (
        req.url !== `/${tenant}/oauth2/v2.0/token` ||
        new URLSearchParams(body).get('code') !== 'fixture-consent'
      ) {
        res.writeHead(400).end();
        return;
      }
      const claims = {
        email: 'delegate@example.test',
        name: 'Delegate',
        tid: tenant,
      };
      const idToken =
        ['{"alg":"none"}', JSON.stringify(claims)]
          .map(part => Buffer.from(part).toString('base64url'))
          .join('.') + '.';
      res.writeHead(200, { 'Content-Type': 'application/json' }).end(
        JSON.stringify({
          access_token: token,
          refresh_token: 'fixture-refresh',
          token_type: 'Bearer',
          expires_in: 3600,
          id_token: idToken,
        })
      );
    });
  })
  .listen(443);

tls
  .createServer(tlsOptions, socket => {
    const capabilities = 'IMAP4rev1 AUTH=XOAUTH2 SASL-IR';
    socket.write(`* OK [CAPABILITY ${capabilities}] fixture ready\r\n`);
    socket.setEncoding('utf8');
    let pending = '';
    let authTag;
    function authenticate(tag, value) {
      const identity = Buffer.from(value, 'base64').toString();
      const expected = `user=${mailbox}\x01auth=Bearer ${token}\x01\x01`;
      socket.write(
        identity === expected
          ? `${tag} OK authenticated\r\n`
          : `${tag} NO access denied\r\n`
      );
    }
    socket.on('data', chunk => {
      pending += chunk;
      while (pending.includes('\r\n')) {
        const end = pending.indexOf('\r\n');
        const line = pending.slice(0, end);
        pending = pending.slice(end + 2);
        if (authTag) {
          authenticate(authTag, line);
          authTag = undefined;
          continue;
        }
        const [tag, command, mechanism, value] = line.split(' ');
        if (command === 'CAPABILITY') {
          socket.write(
            `* CAPABILITY ${capabilities}\r\n${tag} OK capability\r\n`
          );
        } else if (command === 'AUTHENTICATE' && mechanism === 'XOAUTH2') {
          if (value) authenticate(tag, value);
          else {
            authTag = tag;
            socket.write('+ \r\n');
          }
        } else if (
          command === 'EXAMINE' &&
          mechanism.replaceAll('"', '') === 'INBOX'
        ) {
          socket.write(`* 0 EXISTS\r\n${tag} OK [READ-ONLY] examined\r\n`);
        } else {
          socket.write(`${tag} BAD unsupported command\r\n`);
        }
      }
    });
  })
  .listen(993);
