Stripe.api_key = ENV.fetch('STRIPE_SECRET_KEY', nil) if Gem.loaded_specs.key?('stripe')
