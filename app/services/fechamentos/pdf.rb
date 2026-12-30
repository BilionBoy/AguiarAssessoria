# frozen_string_literal: true

module Fechamentos
  # Demonstrativo individual para o corretor: nunca mostra receita, taxa da promotora nem repasse interno.
  module Pdf
    module_function

    def call(fechamento)
      html = ApplicationController.render(template: 'fechamentos/pdf', layout: false,
                                          assigns: { fechamento: fechamento, escala: Solicitacoes::PdfOferta.escala })
      arquivo = WickedPdf.new.pdf_from_string(html, page_size: 'A4', margin: { top: 0, bottom: 0, left: 0, right: 0 },
                                                    enable_local_file_access: true, disable_smart_shrinking: true)
      nome = "demonstrativo-#{fechamento.numero}-#{fechamento.user.primeiro_nome.parameterize}.pdf"
      ServiceResult.sucesso({ arquivo: arquivo, nome: nome })
    end
  end
end
