# Sistema de Orçamentos – Auto Truck

Sistema web de orçamentos da Auto Truck – Estética para Caminhões (Anápolis/GO).

- **Site:** `index.html` (um arquivo só, publicado pelo GitHub Pages).
- **Banco de dados, login e fotos:** Supabase (projeto `autto-truck`).
- **Segurança:** só usuários cadastrados entram; cada um tem permissões próprias
  (criar/editar, histórico, excluir, gerenciar usuários), aplicadas também no banco.
- `supabase/supabase-configuracao.sql`: referência da estrutura do banco.

A chave que aparece no código é a chave *publishable* do Supabase, feita para ficar no site.
Os dados só são liberados para quem está logado.
