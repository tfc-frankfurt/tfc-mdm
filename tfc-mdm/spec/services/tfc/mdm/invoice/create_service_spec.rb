require "rails_helper"
require "pdf-reader"

RSpec.describe Tfc::Mdm::Invoice::CreateService, type: :service do
  describe "basic usage" do
    let(:club) { create(:tfc_mdm_clubs_club, name: "1. TFC Frankfurt") }
    let(:email_address) { create(:tfc_mdm_clubs_email_address, club: club, role: "primary") }
    let(:phone_number) { create(:tfc_mdm_clubs_phone_number, club: club, role: "primary") }
    let(:website) { create(:tfc_mdm_clubs_social_medium, club: club, platform: "www", url: "https://www.tfc-frankfurt.de/") }
    let(:bank_detail) { create(:tfc_mdm_clubs_bank_detail, club: club, role: "primary")}
    let(:sender_address) { create(:tfc_mdm_addresses_address, record: club, line1: "1. TFC Frankfurt") }
    let(:membership) { create(:tfc_mdm_memberships_membership, club: club) }
    let(:recipient_address) { create(:tfc_mdm_addresses_address, record: membership.person, line1: "Jane Doe") }
    let(:invoice) { create(:bgit_invoicing_invoice, owner: membership, invoice_date: Date.today).tap { |i| i.set_invoice_number! } }
    let(:line_items) { create_list(:bgit_invoicing_line_item, 3, invoice: invoice) }
    let(:attributes) { { invoice: invoice } }
    let(:options) { { autosave: true } }

    subject { described_class.new(attributes, options) }

    before(:each) do
      Bgit::Accounting::SeedService.call!
      Bgit::Invoicing::NumberRanges::SeedService.call!
      bank_detail
      email_address
      phone_number
      recipient_address
      website
      sender_address
      line_items
      club.logo.attach(
        io: File.open(Tfc::Mdm::Engine.root.join(*%w(spec files tfc mdm establishment logo example.jpg))),
        filename: 'example.jpg',
        content_type: 'image/jpeg'
      )
    end

    describe "result" do
      subject { super().perform }

      it { expect(subject).to be_a(Rao::Service::Result::Base) }
      it { expect(subject).to be_ok }
      it { expect(subject.errors.full_messages).to match_array([]) }

      it do
        # write the pdf to tmp/invoice.pdf for inspection
        # File.open(Rails.root.join("tmp", "invoice.pdf"), "wb") { |f| f.write(subject.asset) }
        # File.open(Rails.root.join("tmp", "invoice.html"), "wb") { |f| f.write(subject.asset_html) }
      end

      describe "asset" do
        subject { PDF::Reader.new(StringIO.new(super().asset)) }

        it { expect(subject.pages.size).to eq(1) }
        it { expect(subject.pages.first.text).to include("Rechnung") }
      end
    end

    describe "persistence changes" do
      before(:each) { invoice }

      it { expect { subject.perform }.to change { Bgit::Accounting::Vouchers::Voucher.count }.from(0).to(1) }
      it { expect { subject.perform }.to change { Bgit::Accounting::Accounting::Journal.count }.from(0).to(1) }
    end
  end
end
