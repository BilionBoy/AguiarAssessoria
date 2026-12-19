# frozen_string_literal: true

# Resposta padrão dos services: deu certo ou não, o registro e a mensagem para a tela.
ServiceResult = Struct.new(:ok, :registro, :erro, keyword_init: true) do
  def self.sucesso(registro = nil) = new(ok: true, registro: registro)
  def self.falha(erro, registro = nil) = new(ok: false, erro: erro, registro: registro)
  def ok? = ok
end
