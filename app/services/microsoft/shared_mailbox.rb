class Microsoft::SharedMailbox
  HOST = 'outlook.office365.com'.freeze

  def self.verify_access!(address, access_token)
    # EXAMINE checks that the delegate can open the target inbox without changing its contents.
    Timeout.timeout(15) do
      imap = SafeMailServer::ImapClient.new(HOST, port: 993, ssl: true, open_timeout: 5)
      imap.authenticate('XOAUTH2', address, access_token)
      imap.examine('INBOX')
    ensure
      imap&.disconnect
    end
  end
end
