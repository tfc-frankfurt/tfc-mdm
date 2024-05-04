module Tfc
  module Mdm
    module Invoice
      class RenderService < Rao::Service::Base
        class Result < Rao::Service::Result::Base
          attr_accessor :html, :pdf
        end

        attr_accessor :briefkopf,
          :rucksendeangabe,
          :vermerkzone,
          :anschriftzone,
          :informationsblock,
          :textfeld,
          :seitenangabe,
          :fusszeile,
          :additional_css,
          :title

        private

        def _perform
          @result.html = render_html
          @result.pdf = render_pdf!
        end

        def render_html
          html_template
        end

        def render_pdf!
          WickedPdf.new.pdf_from_string(
            html_template,
            page_size: 'A4',
            print_media_type: true,
            margin: {
              top: 0,
              bottom: 0,
              left: 0,
              right: 0
            },
            zoom: 1.33, # fix content not filling whole page
            dpi: 150
          )
        end

        def html_template
          # multiline string with interpolation
          <<-TEMPLATE
            <!DOCTYPE html>
            <html lang="en">
              <head>
                <meta charset="UTF-8" />
                <meta name="viewport" content="width=device-width, initial-scale=1.0" />
                <meta http-equiv="X-UA-Compatible" content="ie=edge" />
                <title>#{title}</title>
                <style>
                  #{css}
                  #{additional_css}
                </style>
                <style>
                @media screen {
                  @page {
                      size: A4;
                      margin: 0;
                    }
                    body {
                      margin: 0;
                      width: 210mm;
                      height: 297mm;
                    }
                    din-5008 {
                      margin: 0mm auto;
                    }

                    body {
                      background: #e0e0e0;
                      margin: 10mm;
                    }
                    din-5008 {
                      background: white;
                      box-shadow: 0 0.5mm 2mm rgba(0, 0, 0, 0.3);
                      margin: 0mm auto;
                    }
                  }

                  @media print {
                    html {
                      height: 299mm; /* fix content spanning across two pages */
                    }
                  }
                </style>
              </head>
            
              <body>
                <din-5008>
                  <briefkopf>#{briefkopf}</briefkopf>
                  <rucksendeangabe>
                    #{rucksendeangabe}
                  </rucksendeangabe>
                  <vermerkzone>#{vermerkzone}</vermerkzone>
                  <anschriftzone>
                    #{anschriftzone}
                  </anschriftzone>
                  <informationsblock>#{informationsblock}</informationsblock>
                  <textfeld>
                    #{textfeld}
                  </textfeld>
                  <seitenangabe>#{seitenangabe}</seitenangabe>
                  <fusszeile>#{fusszeile}</fusszeile>
                </din-5008>
              </body>
            </html>
          TEMPLATE
        end

        def css
          <<-CSS
            din-5008 {
              display: block;
              margin: 0;
              overflow: hidden;
              position: relative;
              box-sizing: border-box;
              page-break-after: always;
              width: 210mm;
              height: 296mm;
              padding-right: 20mm;
            }
            din-5008[form='B'] {
              padding-top: 45mm;
            }
            din-5008 {
              padding-top: 27mm;
            }
            
            /* Falt- und Lochmarken */
            din-5008::before,
            din-5008::after {
              content: '';
              position: absolute;
              left: 0;
              display: block;
              border: 1pt solid var(--markers, rgba(0, 0, 0, 0.3));
              border-left: none;
              border-right: none;
              width: 10mm;
            }
            din-5008::after {
              top: 148.5mm;
              width: 15mm;
              border-bottom: none;
            }
            din-5008::before {
              height: calc(105mm - 1pt);
            }
            din-5008::before {
              top: 87mm;
            }
            din-5008[form='B']::before {
              top: 105mm;
            }
            din-5008[no-markers]::before,
            din-5008[no-markers]::after {
              display: none;
            }
            
            din-5008 briefkopf,
            din-5008 .briefkopf,
            din-5008 rucksendeangabe,
            din-5008 .rucksendeangabe,
            din-5008 vermerkzone,
            din-5008 .vermerkzone,
            din-5008 anschriftzone,
            din-5008 .anschriftzone,
            din-5008 informationsblock,
            din-5008 .informationsblock,
            din-5008 textfeld,
            din-5008 .textfeld,
            din-5008 seitenangabe,
            din-5008 .seitenangabe,
            din-5008 fusszeile,
            din-5008 .fusszeile {
              display: block;
            }
            
            din-5008 briefkopf,
            din-5008 .briefkopf {
              position: absolute;
              top: 0;
              left: 0;
              width: 210mm;
              height: 27mm;
            }
            
            din-5008[form='B'] briefkopf,
            din-5008[form='B'] .briefkopf {
              height: 45mm;
            }
            
            din-5008 rucksendeangabe,
            din-5008 .rucksendeangabe,
            din-5008 vermerkzone,
            din-5008 .vermerkzone,
            din-5008 anschriftzone,
            din-5008 .anschriftzone {
              position: absolute;
              left: 25mm;
              width: 80mm;
            }
            
            din-5008 rucksendeangabe,
            din-5008 .rucksendeangabe {
              font-size: 8pt;
              top: 27mm;
              height: 5mm;
            }
            din-5008[form='B'] rucksendeangabe,
            din-5008[form='B'] .rucksendeangabe {
              display: none;
            }
            
            din-5008 vermerkzone,
            din-5008 .vermerkzone {
              top: 32mm;
              height: 12.7mm;
            }
            din-5008[form='B'] vermerkzone,
            din-5008[form='B'] .vermerkzone {
              top: 45mm;
              height: 17.7mm;
            }
            
            din-5008 anschriftzone,
            din-5008 .anschriftzone {
              top: 44.7mm;
              height: 27.3mm;
            }
            din-5008[form='B'] anschriftzone,
            din-5008[form='B'] .anschriftzone {
              top: 62.7mm;
              height: 27.3mm;
            }
            
            din-5008 informationsblock,
            din-5008 .informationsblock {
              margin: 5mm 0 8.46mm 125mm;
              max-width: 75mm;
              min-height: 40mm;
            }
            din-5008[form='B'] informationsblock,
            din-5008[form='B'] .informationsblock {
              height: 40mm;
            }
            
            din-5008 textfeld,
            din-5008 .textfeld {
              margin: 0 0 4.23mm 25mm;
            }
            
            din-5008 seitenangabe,
            din-5008 .seitenangabe {
              text-align: right;
              margin: 0 0 4.23mm;
            }
            
            din-5008 fusszeile,
            din-5008 .fusszeile {
              position: absolute;
              bottom: 6.5mm;
              left: 25mm;
              width: 165mm;
            }
            
            @media print {
              din-5008 {
                width: 210mm;
              }
            }
          CSS
        end
      end
    end
  end
end
