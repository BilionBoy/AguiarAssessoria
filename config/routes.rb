Rails.application.routes.draw do
  devise_for :users
  resource :troca_senha, only: %i[edit update], controller: 'troca_senha', path: 'trocar-senha'

  root 'admin#index'
  get  'admin/index'
  get  'home/index'

  get 'municipios', to: 'municipios#index', defaults: { format: :json }

  # Rotas Scaffold
  resources :g_tipo_usuarios
  resources :g_sexos
  resources :g_estados
  resources :g_bairros
  resources :g_cidades
  resources :g_tipo_beneficios
  resources :g_tipos_beneficios
  resources :g_margem_tipos
  resources :g_orgaos
  resources :g_status_contratos
  resources :g_status_clientes
  resources :g_tipo_operacoes
  resources :g_bancos
  resources :g_promotoras, path: 'promotoras', except: %i[show destroy]

  # Financeiro (Fase 2, respostas 1 a 7)
  get 'financeiro', to: 'financeiro#index', as: :financeiro
  resources :lancamentos, controller: 'movimentos_corretor', path: 'financeiro/lancamentos', only: %i[index new create] do
    member { patch :cancelar }
  end
  resources :fechamentos, path: 'financeiro/fechamentos', only: %i[new create show destroy] do
    member do
      get :pdf
      patch :pagar
    end
  end
  get 'minhas-comissoes', to: 'minhas_comissoes#index', as: :minhas_comissoes
  get 'minhas-comissoes/:id/demonstrativo', to: 'minhas_comissoes#pdf', as: :demonstrativo_minhas_comissoes
  resources :g_status_users
  resources :e_contratos do
    member do
      get :pdf
      patch :atualizar_status
    end
    collection { get :andamento }
    resources :pendencias_bancarias, path: 'pendencias-banco', only: :create
  end
  # Operação (Fase 2, respostas 12 a 15)
  resources :pendencias_bancarias, path: 'pendencias-banco', only: :index
  patch 'pendencias-banco/:id/responder', to: 'pendencias_bancarias#responder', as: :responder_pendencia_bancaria
  patch 'pendencias-banco/:id/resolver', to: 'pendencias_bancarias#resolver', as: :resolver_pendencia_bancaria
  resources :lotes, only: %i[index new create show] do
    member { post :enviar }
  end
  patch 'lotes/:lote_id/itens/:id', to: 'lote_itens#update', as: :lote_item
  resource :expediente, controller: 'expediente', only: %i[show update] do
    post :especial
    patch 'especial/:modo_id/encerrar', action: :encerrar, as: :encerrar
  end

  # Central de solicitações (ADR-001)
  resources :e_solicitacoes, path: 'solicitacoes', only: %i[index new create show] do
    collection do
      get :fila
      get :avisos, defaults: { format: :json }
    end
    member do
      get :pdf
      patch :assumir
      patch :devolver
      patch :responder
      patch :cancelar
      patch :classificar
    end
    resources :e_pendencias, path: 'correcoes', only: :create
    resources :retornos, only: :create
  end
  # CRM (Fase 2, respostas 8 a 10)
  resources :retornos, only: %i[index update]
  get 'reativar', to: 'reativacao#index', as: :reativacao
  resources :e_pendencias, path: 'correcoes', only: [] do
    member { patch :responder }
  end
  resources :e_operacoes, path: 'operacoes', only: [] do
    member { patch :digitar }
  end
  resources :e_empresas
  resources :e_clientes do
    collection { get :verificar_cpf, defaults: { format: :json } }
  end
  resources :e_metas, only: %i[index] do
    collection { post :definir }
  end
  resources :users, path: 'usuarios', except: %i[show destroy] do
    member { patch :alternar_status }
  end

  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get 'up' => 'rails/health#show', as: :rails_health_check
end
