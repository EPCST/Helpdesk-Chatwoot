require 'rails_helper'

RSpec.describe 'Messenger privacy pages', type: :request do
  it 'provides public Messenger terms with links to the privacy and deletion pages' do
    get '/terms-of-service'

    expect(response).to have_http_status(:ok)
    terms = Nokogiri::HTML(response.body)
    expect(terms.at_css('h1').text).to eq('Terms of Service')
    expect(terms.at_css('main').text).to include('Eastwoods Professional College', 'Facebook Messenger')
    expect(terms.css('nav a').pluck('href')).to contain_exactly('/privacy-policy', '/data-deletion')
    expect(terms.css('script')).to be_empty
  end

  it 'serves the policy and deletion instructions to signed-out visitors without loading the dashboard' do
    get '/privacy-policy'
    expect(response).to have_http_status(:ok)
    policy = Nokogiri::HTML(response.body)
    expect(policy.at_css('main').text).to include('Facebook Messenger', 'Eastwoods Professional College')
    expect(policy.css('script')).to be_empty

    get policy.at_css('a[href="/data-deletion"]')['href']
    expect(response).to have_http_status(:ok)
    instructions = Nokogiri::HTML(response.body)
    expect(instructions.at_css('main').text).to include('private message', 'Data Protection Officer')
    expect(instructions.css('script')).to be_empty
    expect(instructions.at_css('a[href="/privacy-policy"]')).to be_present
  end
end
