# Guía de Exposición — Fase 4 (Online Boutique en AWS)

Documento maestro para la exposición final. Cubre los **4 criterios de la rúbrica (20 pts c/u)**:
1. Resolución exitosa de los 3 retos de AWS (drift, Vault, CloudWatch)
2. Explicación del funcionamiento del código (HCL, scripts, manifiestos)
3. Demostración de la aplicación funcionando
4. Documentación en el portafolio de evidencias

> Duración: 12–15 min + 5 min de preguntas. Vestimenta business casual.
> **Al final de cada sección hay un checklist de evidencia — el portafolio completo suma el 4to criterio.**

---

## PARTE A — MAPA DE LA EXPOSICIÓN (qué decir en cada bloque)

| # | Bloque | Tiempo | Criterio que cubre |
|---|---|---|---|
| 1 | Intro + arquitectura | 2 min | Contexto general |
| 2 | Demo en vivo de la tienda | 3 min | ✅ Demostración (20 pts) |
| 3 | Reto 1 — Drift de Terraform | 3 min | ✅ Reto 1 + código HCL |
| 4 | Reto 2 — Vault y seguridad | 3 min | ✅ Reto 2 + código |
| 5 | Reto 3 — CloudWatch | 2 min | ✅ Reto 3 + código |
| 6 | Cierre + portafolio | 1 min | ✅ Documentación |

---

## PARTE B — BLOQUE 1: INTRO + ARQUITECTURA (2 min)

### Qué poner en la lámina
- Diagrama `docs/arquitectura-fase4.png` casi a pantalla completa
- Una frase: *"Un repositorio → build automático → registry → clúster, con secretos y logs centralizados"*

### Lo que te aprendes (explicación)
El flujo completo es:

```
Código (GitHub) → GitHub Actions (CI) → Docker → Amazon ECR
     → EKS Auto Mode (Kubernetes) → Helm → Online Boutique
     + Vault (EC2 aparte, secretos) + CloudWatch (logs)
     + Terraform (toda la infra en código) + Ansible (config de Vault)
```

- **GitHub Actions**: 2 workflows — `ci.yml` construye 13 imágenes Docker y las publica en ECR; `vault-smoke.yml` prueba la autenticación OIDC contra Vault
- **EKS Auto Mode**: los nodos se crean/solan solos según la carga — por eso las IPs cambian
- **Helm**: el release `onlineboutique` despliega los 14 pods de golpe
- **Vault en EC2 separada**: los secretos viven FUERA del clúster, en disco EBS cifrado
- **Caddy**: proxy en la misma EC2 de Vault → da links públicos estables con HTTPS real

### Lo que dices
> "Tomé la app de ejemplo de Google, Online Boutique — 11 microservicios — y la migré completa a AWS: el código construye imágenes en GitHub Actions, las publica en ECR, y Helm las despliega en un clúster EKS. Encima de eso construí la capa de seguridad con Vault y la de observabilidad con CloudWatch — todo la infraestructura declarada en Terraform."

### Pregunta probable
- **"¿Por qué EKS Auto Mode y no node groups?"** → Auto Mode crea nodos bajo demanda y los apaga cuando no hay carga — en un laboratorio con créditos limitados, pagamos solo lo que corre. La contraparte: las IPs de los nodos cambian, lo que resolvimos con un proxy de entrada estable.

---

## PARTE C — BLOQUE 2: DEMO EN VIVO (3 min — criterio "Demostración")

### Links finales (tener abiertos en tabs ANTES de empezar)

| Link | Qué es |
|---|---|
| `https://boutique-3-229-76-82.sslip.io/` | **La tienda** — HTTPS, candado verde, abre en cualquier dispositivo |
| `https://3-229-76-82.sslip.io/ui/` | **Vault UI** — login con token |
| `http://ec2-3-229-76-82.compute-1.amazonaws.com/` | Tienda por el dominio AWS (alterno, solo HTTP) |

### Guion de la demo (practica este orden)

1. **Home** → se ven productos con precios en dólares → cambiar a MXN (muestra `currencyservice` trabajando)
2. **Entrar a un producto** → "Add to cart"
3. **Registro de usuario** → correo + contraseña → el header muestra tu nombre
4. **Intentar reseñar SIN haber comprado** → la página lo bloquea ("solo compradores verificados")
5. **Checkout** → completar orden con la tarjeta de prueba del demo
6. **Volver al producto** → ahora SÍ deja reseñar → 4-5 estrellas + comentario → aparece publicada
7. **Abrir Vault UI** en otra pestaña → login con token → mostrar `kv/reviewservice`

### Lo que te aprendes (por si preguntan cómo funciona)
- El login guarda la contraseña como **hash scrypt**, nunca texto plano
- La autorización de reseñas se valida **en el servidor** (PostgreSQL): aunque alguien envíe el POST a mano, sin compra registrada responde **403**
- El header con tu nombre viene de la **cookie de sesión**

### Preguntas probables
- **"¿Dónde viven los usuarios?"** → PostgreSQL (`postgres-review-db` pod) del `reviewservice`
- **"¿Qué pasa si el pod se reinicia?"** → el PVC/volumen persiste; los datos de Vault están en EBS fuera del clúster
- **"¿Por qué ese dominio raro (sslip)?"** → los nodos EKS son efímeros; Caddy en la EC2 con Elastic IP da el punto de entrada estable + certificado Let's Encrypt real. Los dominios `amazonaws.com` no admiten certificados de CA pública — es política de Let's Encrypt, no un error mío.

### Plan B (OBLIGATORIO tenerlo)
Video grabado de 60 seg: registro → compra → reseña. Si falla la red ese día, dices "tengo el flujo grabado" y sigues — la rúbrica evalúa la demo, no el medio.

---

## PARTE D — BLOQUE 3: RETO 1 — DRIFT DE TERRAFORM (3 min)

### Qué pedía el reto
Modificar manualmente algo en la consola y demostrar que `terraform plan` detecta la diferencia entre **estado real (AWS)** y **estado deseado (HCL)**.

### Lo que hice (los pasos reales del proyecto)
1. Borré a mano la regla **SSH (puerto 22)** del Security Group de Vault en la consola AWS
2. Corrí `terraform plan -detailed-exitcode` → Terraform reportó `Plan: 0 to add, 1 to change, 0 to destroy` con el bloque `+ ingress` que faltaba
3. `terraform apply` → la regla se restauró sola → verificado en consola

### Capturas que van en la lámina
- Consola AWS: SG **sin** la regla SSH (el "antes")
- Terminal: el `terraform plan` mostrando `+ from_port = 22` y `Plan: 0 to add, 1 to change`
- Consola AWS: SG **con** la regla restaurada (el "después")
- Backup: `docs/evidencias/fase4/reto1-terraform-plan-drift.log`

### Lo que te aprendes (explicación del código — criterio 2)

El Security Group completo se declara en `terraform/vault/main.tf`:

```hcl
resource "aws_security_group" "vault" {
  ingress {                       # SSH solo admin
    from_port   = 22
    cidr_blocks = [var.admin_cidr]
  }
  ingress {                       # Vault API solo para EKS
    from_port       = 8200
    security_groups = [var.eks_sg_id]
  }
  ingress {                       # UI pública en 443 (demo)
    from_port   = 443
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {                        # NodePort → Caddy alcanza el frontend
    from_port   = 30000
    to_port     = 32767
    cidr_blocks = [data.aws_vpc.existing.cidr_block]
  }
}
```

**Cómo Terraform detecta el drift:**
1. El `.tfstate` (en S3 + lock DynamoDB) guarda la "última verdad conocida"
2. `terraform plan` lee el estado REAL de AWS vía API (`DescribeSecurityGroups`)
3. Compara real vs deseado → el bloque `-`/`+` muestra la diferencia
4. `apply` reconcilia: AWS vuelve a lo que dice el código

**Justificación de diseño (si preguntan "¿por qué así?"):**
- Backend remoto S3+DynamoDB → el estado no vive en mi laptop; DynamoDB evita que 2 applies corran a la vez
- `ignore_changes = [ami]` en la EC2 → Amazon publica AMIs nuevos y Terraform quería **recrear la máquina** cada vez; lo fijamos para que el AMI sea inmutable tras el primer deploy (lección aprendida a la fuerza: Vault fue recreado 2 veces por esto)

### Lo que dices
> "Declaré todo el firewall en código. Borré la regla SSH en la consola a propósito, y Terraform detectó la discrepancia en el plan: una regla faltante que propone recrear. Al aplicar, la infraestructura real volvió a coincidir con el código — eso es la promesa de IaC: el código es la fuente de verdad."

### Preguntas probables
- **"¿Qué pasa si el drift es al revés (agregan algo que no está en el código)?"** → Terraform también lo detecta: propone **borrarlo** para volver al estado deseado.
- **"¿Y si pierdo el tfstate?"** → está versionado en S3; si se perdiera, `terraform import` reconstruye el estado desde AWS.
- **"¿Por qué esto importa en un equipo real?"** → porque en prod 5 personas tocan la consola; sin drift detection nadie sabe qué cambió, cuándo ni por qué se rompió algo.

---

## PARTE E — BLOQUE 4: RETO 2 — VAULT (3 min)

### Qué pedía el reto
EC2 para Vault con SG configurado (puerto 8200) + UI accesible por IP pública/DNS.

### Lo que construí (y supera el reto)
- EC2 dedicada (`t3.small`) con **EBS de 20 GB cifrado** para Raft — los datos sobreviven aunque la máquina muera (probado 2 veces: mismo Cluster ID `1c44509e-...` tras recrearse)
- **Elastic IP fija** `3.229.76.82` → DNS estable
- SG: 8200 solo desde el SG del clúster + IP admin; 443 público para la UI; 22 solo admin
- TLS con CA propia + **Caddy** sirviendo la UI en HTTPS real (`3-229-76-82.sslip.io/ui`)
- **Shamir 5 shares / umbral 3** — nadie abre la bóveda solo
- Autenticación **OIDC/JWT**, no tokens guardados:
  - GitHub Actions: rol `github-ci-probe` — bound claims al repo + rama `main` + workflow exacto, token de 5 min
  - VSO en EKS: rol `reviewservice-vso` — bound al ServiceAccount `reviewservice-vault-reader`, token de 5 min
- **ACLs de privilegio mínimo**: `github-ci-probe` lee solo `kv/ci/probe`; `reviewservice` solo lo suyo

### Capturas que van en la lámina
- EC2 detail: estado `Running`, EIP `3.229.76.82`, instance ID
- Pestaña Security: reglas 443/8200/22 con sus orígenes
- Vault UI logueada mostrando `kv/` con `reviewservice`
- GitHub Actions `vault-smoke.yml` en verde
- Terminal: ACL demo (permitido/denegado) + `bound_claims` del rol JWT
- **Bonus:** `vault status` → `Sealed: false`, `Cluster ID` constante

### Lo que te aprendes (explicación del código)

**El flujo OIDC de GitHub (el corazón del reto):**

```
workflow corre en GitHub
  → GitHub firma un JWT (OIDC token) con claims: repo, rama, workflow
  → el job lo manda a Vault: auth/jwt/login
  → Vault verifica la firma con el OIDC discovery de GitHub
  → valida bound_claims (repo exacto, rama main, workflow exacto)
  → devuelve token Vault con policy github-ci-probe, TTL 5min
```

Configurado por `scripts/vault/configure-github-auth.sh`:

```bash
vault write auth/jwt/role/github-ci-probe \
  bound_audiences="https://github.com/OnlineBoutique-DevOps" \
  bound_claims.repository="OnlineBoutique-DevOps/online-boutique-devops" \
  bound_claims.ref="refs/heads/main" \
  token_ttl=5m token_max_ttl=5m \
  policies="github-ci-probe"
```

**El flujo VSO (pod → secreto):**

```
reviewservice arranca
  → su ServiceAccount lleva un JWT de Kubernetes
  → Vault Secrets Operator lo cambia por un token Vault (rol reviewservice-vso)
  → VSO lee kv/reviewservice y lo materializa como Secret de K8s
  → el pod lo monta como env vars — y se sincroniza solo si Vault cambia
```

**Justificaciones de diseño (memorizar 2-3):**
- *¿Por qué Raft en EBS y no un servicio gestionado?* → HCP Vault/Secrets Manager cuestan o no están en Academy; Raft integrado + EBS cifrado da la misma garantía (datos sobreviven a la máquina) por centavos
- *¿Por qué fuera del clúster?* → si Vault estuviera EN EKS y el clúster se cae/recrea, pierdes los secretos del propio clúster — la caja fuerte no debe vivir dentro de la casa que protege
- *¿Por qué OIDC y no un token estático?* → un token guardado es un secreto que hay que proteger con otro secreto (regresión infinita). La identidad verificable (repo/rama/workflow o ServiceAccount) no se puede robar desde el código

### Lo que dices
> "Vault vive en una EC2 dedicada con disco cifrado — sobrevivió a que la instancia se recreara dos veces, mismo Cluster ID. Nadie guarda contraseñas: GitHub Actions demuestra su identidad con un JWT firmado por GitHub que Vault valida contra el repo, la rama y el workflow exactos; los pods hacen lo mismo con su ServiceAccount. Los tokens duran 5 minutos y cada rol solo abre su propio secreto."

### Preguntas probables
- **"¿Qué pasa si la EC2 de Vault muere?"** → nueva EC2 + mismo EBS + misma EIP = mismo Vault (el Cluster ID lo prueba). El unseal necesita 3 de 5 llaves.
- **"¿Y si roban el token de un pod?"** → vive 5 minutos y solo lee `kv/reviewservice`. Daño mínimo y acotado.
- **"¿Por qué 3 de 5 llaves?"** → quorum: tolera perder 2 llaves sin que nadie solo pueda abrir la bóveda.
- **"¿Dónde está el root token?"** → cifrado con GPG en mi equipo, fuera de todo sistema. La operación real nunca lo usa.

---

## PARTE F — BLOQUE 5: RETO 3 — CLOUDWATCH (2 min)

### Qué pedía el reto
Log Groups creados **desde Terraform** + generar tráfico y ver los eventos en CloudWatch.

### Lo que construí
- `terraform/cloudwatch.tf` crea 2 log groups con `retention_in_days = 7`:
  - `/online-boutique/application` → logs de los 14 microservicios
  - `/aws/eks/online-boutique-cluster/cluster` → apiserver, audit, authenticator, scheduler (adoptado vía `import` — AWS lo crea solo al nacer el clúster)
- **Fluent Bit como DaemonSet** (`kubernetes/cloudwatch/`) → un agente por nodo que hace `tail` de `/var/log/containers/*.log`, enriquece con metadata de K8s y publica en CloudWatch → **un stream por microservicio**
- Generé tráfico real (registros, checkouts, reseñas) → **4,500+ eventos** en Live Tail, cada request con `http.req.id` correlacionable entre servicios

### Capturas que van en la lámina
- CloudWatch → Log groups: los 2 grupos con retención "1 semana"
- `/online-boutique/application` → los ~12 streams (frontend, cartservice, reviewservice…)
- Eventos JSON del stream `frontend` (con `http.req.id`, métodos GET/POST)
- Live Tail en vivo o la captura de 4,533 eventos
- `kubectl get pods -n amazon-cloudwatch` → `fluent-bit Running`

### Lo que te aprendes (explicación del código)

```hcl
resource "aws_cloudwatch_log_group" "application" {
  name              = "/online-boutique/application"
  retention_in_days = 7
}
```

Pipeline del log: `contenedor → stdout → /var/log/containers → Fluent Bit (DaemonSet) → CloudWatch PutLogEvents → stream por servicio`

**Limitación honesta (puntos por admitirla):** lo ideal sería IRSA (rol IAM atado al ServiceAccount) pero AWS Academy bloquea `iam:CreateRole`/`AttachRolePolicy` — el fallback documentado es un Secret de K8s con las credenciales temporales, renovadas por el wake script.

### Lo que dices
> "Los 14 servicios escriben logs en nodos que nacen y mueren solos — un DaemonSet de Fluent Bit los recoge en cada nodo y los centraliza en CloudWatch, separados por servicio, con retención de 7 días gestionada por Terraform. Para probarlo generé tráfico real y aparecieron más de 4,500 eventos en tiempo real, rastreables por request ID entre microservicios."

### Preguntas probables
- **"¿Por qué retención de 7 días?"** → por defecto los logs nunca expiran y cobran por GB-mes; en un lab con créditos limitados, una semana basta para auditar.
- **"¿Por qué un stream por servicio?"** → filtrado: si `reviewservice` falla, ves solo su ruido, no los otros 13.
- **"¿Y la auditoría?"** → el grupo del clúster incluye `kube-apiserver-audit`: cada llamada a la API de K8s queda registrada (quién desplegó qué, cuándo).

---

## PARTE G — CIERRE (1 min)

> "El proyecto cubre el ciclo completo: código → CI → registry → clúster → app funcionando, con secretos centralizados, observabilidad e infraestructura reproducible. La prueba de fuego: cuando una cuenta de Academy se quedó sin créditos, el código reconstruyó TODO en otra cuenta — eso es exactamente lo que promete DevOps. Gracias."

---

## PARTE H — PORTAFOLIO DE EVIDENCIAS (criterio 4 — checklist final)

### Evidencias en el repo

| Evidencia | Archivo |
|---|---|
| Log del drift + reconciliación | `docs/evidencias/fase4/reto1-terraform-plan-drift.log`, `reto1-terraform-apply-reconcile.log` |
| Log groups y streams | `docs/evidencias/fase4/reto3-log-groups.txt`, `reto3-log-streams.txt` |
| Documento de arquitectura | `docs/arquitectura-fase4.png` |
| Evidencia narrada completa | `EVIDENCIA-FASE4.md` |

### Capturas de consola necesarias (guardar todas en `docs/evidencias/fase4/capturas/`)

**Reto 1:** ☐ SG sin regla SSH ☐ `terraform plan` con `1 to change` ☐ SG restaurada
**Reto 2:** ☐ EC2 detail (ID + EIP + Running) ☐ pestaña Security con reglas ☐ Vault UI con `kv/` abierto ☐ smoke test verde ☐ ACL demo (denegado/permitido) ☐ `vault status` (Sealed:false + Cluster ID)
**Reto 3:** ☐ lista de log groups ☐ streams por servicio ☐ eventos JSON con req.id ☐ fluent-bit Running
**App:** ☐ home ☐ registro ☐ login con nombre ☐ bloqueo de reseña ☐ checkout ☐ reseña publicada con estrellas ☐ header de usuario

### Estructura del portafolio (para entregar)
```
portafolio-fase4/
├── 00-portada y resumen ejecutivo
├── 01-arquitectura (diagrama + explicación)
├── 02-reto1-drift (pasos, capturas, output plan)
├── 03-reto2-vault (EC2, SG, UI, OIDC, ACLs, persistencia)
├── 04-reto3-cloudwatch (log groups, streams, eventos)
├── 05-aplicación (features nuevos + demo)
├── 06-infraestructura-como-código (snippets HCL/scripts)
└── 07-conclusiones y limitaciones conocidas
```

---

## PARTE I — ANTES DE LA EXPOSICIÓN (checklist del día)

1. ☐ Refrescar credenciales AWS Academy en `~/.aws/credentials`
2. ☐ `wsl -d Ubuntu-22.04 -u palomagmt bash /home/palomagmt/vault-wake.sh` (levanta todo + actualiza el link)
3. ☐ Verificar `https://boutique-3-229-76-82.sslip.io/` carga
4. ☐ Generar token de Vault fresco (2h) para la UI
5. ☐ Tabs abiertas: tienda, Vault UI, consola CloudWatch, consola EC2/SG, GitHub Actions
6. ☐ Video de respaldo en el celular o en disco
7. ☐ Ensayo completo: ≤15 min

### Si algo falla en vivo
- **Tienda no carga** → el lab está dormido o los nodos siguen arrancando; enseña el video
- **Vault pide token** → es lo correcto; úsalo como argumento ("nadie entra sin credencial")
- **Pregunta que no sabes** → "buena pregunta, eso quedó como limitación documentada" (hay varias honestas: IRSA, WAF, HA de Vault)
