FactoryBot.define do
  factory :tfc_mdm_clubs_bank_detail, class: 'Tfc::Mdm::Clubs::BankDetail' do
    association(:club, factory: :tfc_mdm_club)
    role { "MyString" }
    owner { "MyString" }
    iban { "MyString" }
    bic { "MyString" }
    note { "MyText" }
  end
end
