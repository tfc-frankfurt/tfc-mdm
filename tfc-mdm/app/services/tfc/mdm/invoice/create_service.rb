module Tfc
  module Mdm
    module Invoice
      class CreateService < Rao::Service::Base
        class Result < Rao::Service::Result::Base
          attr_accessor :asset, :voucher, :journal, :asset_html
        end

        attr_accessor :invoice

        validates :invoice, presence: true
        validates :invoice_number, presence: true
        validates :invoice_date, presence: true
        validates :recipient_address, presence: true
        validates :sender_address, presence: true
        validates :bank_detail, presence: true
        validates :email_address, presence: true
        validates :phone_number, presence: true
        validates :website, presence: true

        private

        def _perform
          @result.asset, @result.asset_html = build_asset!
          @result.voucher = build_voucher
          @result.journal = build_journal
          @result.voucher.journal = @result.journal
        end

        def bank_detail
          @bank_detail ||= invoice.owner.club.primary_bank_detail
        end

        def email_address
          @email_address ||= invoice.owner.club.primary_email_address
        end

        def phone_number
          @phone_number ||= invoice.owner.club.primary_phone_number
        end

        def recipient_address
          @recipient_address ||= invoice.owner.person.addresses.first
        end

        def sender_address
          @sender_address ||= invoice.owner.club.addresses.first
        end

        def website
          @website ||= invoice.owner.club.social_media_website
        end

        def club
          @club ||= invoice.owner.club
        end

        def invoice_date
          @invoice_date ||= invoice.invoice_date
        end

        def invoice_number
          @invoice_number ||= invoice.invoice_number
        end

        def membership_number
          @membership_number ||= invoice.owner.membership_number
        end

        def recipient_address_html
          <<-HTML
            #{recipient_address.line1}<br />
            #{recipient_address.line2}<br />
            #{recipient_address.street}<br />
            #{recipient_address.zipcode} #{recipient_address.city}<br />
            #{recipient_address.country}
          HTML
        end

        def fusszeile_html
          # <b>#{club.name}</b> | #{recipient_address.line1} #{recipient_address.street} #{recipient_address.zipcode} #{recipient_address.city} #{recipient_address.country}
          <<-HTML
            <table class="w-100 text-xxs">
              <tbody>
                <tr>
                  <td width="33%" class="align-top">
                    #{sender_address.line1}
                    <br />#{sender_address.line2}
                    <br />#{sender_address.street}
                    <br />#{sender_address.zipcode} #{sender_address.city}
                    <br />Tel: #{phone_number.number}
                    <br />Mail: #{email_address.email}
                    <br />Web: #{website.url}
                  </td>
                  <td width="33%" class="align-top">
                  #{%i[vat_identifier tax_number].collect { |attr| "#{club.class.human_attribute_name(attr)}: #{club.send(attr)}" }.join("<br />")}
                  </td>
                  <td width="33%" class="text-right align-top">
                    <span class="text-left">
                      #{bank_detail.account_holder}
                      <br />#{bank_detail.bank_name}
                      <br />IBAN: #{bank_detail.iban}
                      <br />BIC: #{bank_detail.bic}
                    </span>
                  </td>
                </tr>
              </tbody>
            </table>
          HTML
        end

        def club_logo
          @club_logo ||= club.logo
        end

        def base64_encoded_logo
          return unless club_logo.attached?
          @base64_encoded_logo ||= Base64.strict_encode64(club_logo.open { |f| f.read })
        end

        def briefkopf_html
          <<-HTML
            <img id="main-logo" src="data:#{club_logo.content_type};base64,#{base64_encoded_logo}" />
          HTML
        end

        def informationsblock_html
          <<-HTML
            <table class="text-xs ml-auto">
              <tbody>
                <tr>
                  <td class="text-right">Rechnungsnr.:</td>
                  <td class="text-right">#{invoice_number}</td>
                </tr>
                <tr>
                  <td class="text-right">Mitgliedsnr.:</td>
                  <td class="text-right">#{membership_number}</td>
                </tr>
                <!--
                <tr>
                  <td class="text-right">Kundennr.:</td>
                  <td class="text-right"></td>
                </tr>
                <tr>
                  <td class="text-right">Kunden-USt-IdNr.:</td>
                  <td class="text-right"></td>
                </tr>
                -->
                <tr>
                  <td class="text-right">Datum:</td>
                  <td class="text-right">#{invoice_date}</td>
                </tr>
                <tr>
                  <td class="text-right">Leistungszeitraum:</td>
                  <td class="text-right">#{invoice.shipping_date}</td>
                </tr>
                <tr>
                  <td class="text-right"></td>
                  <td class="text-right">#{invoice.shipping_end_date}</td>
                </tr>
              </tbody>
            </table>
          HTML
        end

        def textfeld_html
          <<-HTML
            <h1>Rechnung #{invoice.invoice_number}</h1>
            <p>Wir bedanken uns für Ihren Auftrag und erlauben uns, Ihnen folgende Leistungen in Rechnung zu stellen:</p>
            <table class="w-100">
              <thead>
                <tr class="border-bottom">
                  <th>Pos.</th>
                  <th>Bezeichnung</th>
                  <th>Menge</th>
                  <th>Einheit</th>
                  <th class="text-right">Einzel €</th>
                  <th class="text-right">Gesamt €</th>
                </tr>
              </thead>
              <tbody>
                #{invoice.line_items.each_with_index.map { |li, i| line_item_html(i + 1, li) }.join("\n")}
              </tbody>
              <tfoot>
                <tr class="border-top">
                  <td colspan="5">Zwischensumme (netto)</td>
                  <td class="text-right">#{net_amount_sum}</td>
                </tr>
                #{tax_rate_percentages.map { |trp| tax_rate_html(trp) }.join("\n")}
                <tr>
                  <td colspan="5">Gesamtbetrag</td>
                  <td class="text-right">#{gross_amount_sum}</td>
                </tr>
              </tfoot>
            </table>
            <p>Bitte überweisen Sie den Rechnungsbetrag innerhalb von 14 Tagen auf unser Konto.</p>
          HTML
        end

        def line_item_html(index, line_item)
          <<-HTML
            <tr>
              <td>#{index}</td>
              <td>
                <b>#{line_item.name}</b><br />
                <small>#{line_item.description}</small>
              </td>
              <td>#{line_item.quantity}</td>
              <td>#{line_item.unit_name}</td>
              <td class="text-right">#{line_item.unit_net_amount}</td>
              <td class="text-right">#{line_item.net_amount}</td>
            </tr>
          HTML
        end

        def net_amount_sum
          invoice.line_items.sum(&:net_amount)
        end

        def gross_amount_sum
          invoice.line_items.sum(&:gross_amount)
        end

        def tax_rate_percentages
          @tax_rate_percentages ||= invoice.line_items.map(&:tax_rate_percentage).uniq
        end

        def tax_rate_html(tax_rate_percentage)
          <<-HTML
            <tr>
              <td colspan="5">Umsatzsteuer #{tax_rate_percentage}%</td>
              <td class="text-right">#{invoice.line_items.select { |li| li.tax_rate_percentage == tax_rate_percentage }.sum(&:tax_amount)}</td>
            </tr>
          HTML
        end

        def additional_css
          <<-CSS
            table {
              border-collapse: collapse;
            }

            th, td {
              text-align: left;
            }

            .align-top {
              vertical-align: top;
            }

            .ml-auto {
              margin-left: auto;
            }
            
            .w-100 {
              width: 100%;
            }

            .text-sm {
              font-size: 0.875rem;
              line-height: 1.25rem;
            }

            .text-xs {
              font-size: 0.75rem;
              line-height: 1rem;
            }

            .text-xxs {
              font-size: 0.625rem;
              line-height: 0.75rem;
            }

            .text-right {
              text-align: right;
            }

            .border-bottom {
              border-bottom: 1px solid black;
            }

            .border-top {
              border-top: 1px solid black;
            }

            #main-logo {
              position: absolute;
              top: 10mm;
              right: 20mm;
              max-height: 20mm;
              aspect-ratio: attr(width) / attr(height);
            }
          CSS
        end

        def build_asset!
          result = RenderService.call!(
            briefkopf: briefkopf_html,
            rucksendeangabe: "#{sender_address.line1} | #{sender_address.street} | #{sender_address.zipcode} #{sender_address.city}",
            vermerkzone: nil,
            anschriftzone: recipient_address_html,
            informationsblock: informationsblock_html,
            textfeld: textfeld_html,
            seitenangabe: "Seite 1 / 1",
            fusszeile: fusszeile_html,
            additional_css: additional_css,
            title: invoice_number
          )
          return result.pdf, result.html
        end

        def build_voucher
          Bgit::Accounting::Vouchers::Voucher.new(
            # contact: invoice.owner.person,
            kind: "sales_invoice",
            number: invoice.invoice_number,
            issue_date: invoice.invoice_date,
            due_date: invoice.invoice_date + 14.days,
            amount_cents: invoice.total_gross_amount_cents,
            note: "#{invoice.line_items.first.name}: #{invoice.line_items.first.description}"
          ).tap do |v|
            v.asset.attach(io: StringIO.new(@result.asset), filename: invoice_filename, content_type: "application/pdf")
          end
        end

        def invoice_filename
          @invoice_filename ||= "invoice_#{invoice.invoice_number}.pdf"
        end

        # 4000 Echte Mitgliedsbeiträge
        # 12000 Bank
        #
        # Buchungssatz: 4000 Echte Mitgliedsbeiträge an 12000 Bank -> 100,00 €
        def build_journal
          Keepr::Journal.new(
            accountable: invoice.owner,
            date: invoice.invoice_date,
            keepr_postings_attributes: [
              { keepr_account: account_4000, amount: invoice.total_gross_amount, side: 'credit' },
              { keepr_account: account_1200, amount: invoice.total_gross_amount, side: 'debit' }
            ]
          )
        end

        def account_1200
          @account_1200 ||= Bgit::Accounting::Accounting::Account.find_by!(number: "1200")
        end
        
        def account_4000
          @account_4000 ||= Bgit::Accounting::Accounting::Account.find_by!(number: "4000")
        end

        def save
          ActiveRecord::Base.transaction do
            @result.voucher&.save!
            @result.journal&.save!
          end
        end
      end
    end
  end
end
