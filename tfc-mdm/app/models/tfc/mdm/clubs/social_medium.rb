module Tfc::Mdm
  class Clubs::SocialMedium < ApplicationRecord
    include Tfc::Mdm::Model::UuidConcern

    belongs_to :club

    validates :handle, presence: true
    validates :platform, presence: true, uniqueness: { scope: :club_id }
    validates :url, presence: true
  end
end
