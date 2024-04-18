module Tfc
  module Mdm
    module Invoice
      class CreateService < Rao::Service::Base
        class Result < Rao::Service::Result::Base
          attr_accessor :asset, :voucher, :journal
        end

        attr_accessor :invoice

        validates :invoice, presence: true
        validates :invoice_number, presence: true
        validates :recipient_address, presence: true
        validates :sender_address, presence: true

        private

        def _perform
          @result.asset = build_asset!
          @result.voucher = build_voucher
          # @result.journal = build_journal
        end

        def recipient_address
          @recipient_address ||= invoice.owner.person.addresses.first
        end

        def sender_address
          @sender_address ||= invoice.owner.club.addresses.first
        end

        def club
          @club ||= invoice.owner.club
        end

        def invoice_number
          @invoice_number ||= invoice.invoice_number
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
                    <br />#{sender_address.street}
                    <br />#{sender_address.zipcode} #{sender_address.city}
                    <br />Tel.:
                    <br />a@b.com
                    <br />www.c.de
                  </td>
                  <td width="33%" class="align-top">
                    UstIdNr.:
                    <br />Steuernummer:
                  </td>
                  <td width="33%" class="text-right align-top">
                    <span class="text-left">
                      Jane Doe
                      <br />Bank
                      <br />IBAN: DE12 3456 7890 1234 5678 90
                      <br />BIC: ABCDEF1GHI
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
                  <td class="text-right">Kundennr.:</td>
                  <td class="text-right"></td>
                </tr>
                <tr>
                  <td class="text-right">Kunden-USt-IdNr.:</td>
                  <td class="text-right"></td>
                </tr>
                <tr>
                  <td class="text-right">Datum:</td>
                  <td class="text-right"></td>
                </tr>
                <tr>
                  <td class="text-right">Leistungszeitraum:</td>
                  <td class="text-right"></td>
                </tr>
                <tr>
                  <td class="text-right"></td>
                  <td class="text-right"></td>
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
          RenderService.call!(
            briefkopf: briefkopf_html,
            rucksendeangabe: "#{sender_address.line1} | #{sender_address.street} | #{sender_address.zipcode} #{sender_address.city}",
            vermerkzone: nil,
            anschriftzone: recipient_address_html,
            informationsblock: informationsblock_html,
            textfeld: textfeld_html,
            seitenangabe: "Seite 1 / 1",
            fusszeile: fusszeile_html,
            additional_css: additional_css
          ).pdf
        end

        def build_voucher
        end

        # 4000 Echte Mitgliedsbeiträge
        # 12000 Bank
        #
        # Buchungssatz: 4000 Echte Mitgliedsbeiträge an 12000 Bank -> 100,00 €
        def build_journal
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
