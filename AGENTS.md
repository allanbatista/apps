Esse projeto é um wrapper de varios outros apps e website para esses apps.

- apps/{appname}
- website/

# apps

Todos os apps:
- pasta: `apps/{appname}`
- package name: `br.com.allanbatista.{appname}` (sem hífens/espaços)
- grupo de testadores: `testadores`
- playstore: allan.souza.batista.1991@gmail.com
- ao criar um novo app, criar obrigatoriamente sua área correspondente no `website/` (entrada no catálogo, ícone, capturas, imagem OG, política de privacidade, termos de uso, metadados, `sitemap.xml` e testes)

# website

- deploy: cloudflare workers
- contato: allan@allanbatista.com.br
- domain: apps.allanbatista.com.br
- app hotsite: `/{appname}`
- app politicas: `/{appname}/termos-de-uso` e `/{appname}/politica-de-privacidade`

