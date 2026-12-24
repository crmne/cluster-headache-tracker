# Turns an identifying username into a made-up one, like "quiet-river-4821". It's
# a keyed digest, so the same address always gives the same name, which lets
# someone sign in with their old address without us keeping it, and the name
# alone says nothing about the address.
module User::MadeUpUsername
  ADJECTIVES = %w[
    amber autumn brave bright calm clear clever coastal cosy crisp curious distant
    early easy evening fair fearless free fresh gentle golden good grand green
    happy hidden honest humble jolly keen kind light lively lucky mellow merry
    mild misty modest morning neat nimble noble northern open patient plain polite
    proud quick quiet rapid ready silver simple smooth snowy steady sunny swift
    tidy warm wild wise
  ].freeze
  NOUNS = %w[
    acorn anchor badger beacon birch breeze bridge brook canyon cedar cloud comet
    coral creek dolphin dune eagle ember falcon fern finch forest fox garden
    glacier grove harbor hawk heron hill island lagoon lake lantern lark leaf
    maple meadow moon mountain oak ocean orchard otter owl path pebble pine
    planet pond rain reef river robin sail sparrow spruce star stone summit
    swan valley willow wren
  ].freeze

  extend self

  def for(username)
    adjective, noun, number = digest(username).unpack("NNN")

    format("%s-%s-%04d", ADJECTIVES[adjective % ADJECTIVES.size], NOUNS[noun % NOUNS.size], number % 10_000)
  end

  private
    def digest(username)
      OpenSSL::HMAC.digest("SHA256", key, username.to_s.strip.downcase)
    end

    def key
      @key ||= ActiveRecord::Encryption.key_generator.derive_key_from("users.made_up_username")
    end
end
