# ADR-13: Two Terraform roots, state in a bucket the first root creates

Status: Accepted
Date: 2026-11-30
Relates to: ADR-10, NFR-17, NFR-18

## Context

ADR-10 says every cloud resource is defined in Terraform. Three things do not
fit neatly into one Terraform configuration:

- Terraform needs somewhere to keep its state before it has created anything.
- Some resources are created once and must never be deleted by accident (the
  project, the state bucket). Others are replaced on every deploy (Cloud Run
  revisions).
- A Cloud Run service cannot be created until its image exists in a registry,
  and the registry is itself a Terraform resource.

## Decision

1. **Two roots.** `infra/bootstrap` holds the project, the enabled APIs, the
   state bucket and the Artifact Registry repository. `infra/envs/dev` holds
   the service accounts and the Cloud Run services. `envs/dev` reads the
   project ID, region and image path from bootstrap's outputs through
   `terraform_remote_state`, so each value is written in one place.
2. **State in Cloud Storage.** Both roots keep state in one versioned bucket,
   under different prefixes (`bootstrap`, `envs/dev`). The bucket is created by
   the bootstrap root: its first apply ran with local state, which was then
   moved into the bucket with `terraform init -migrate-state`.
3. **Protection on the bootstrap root.** The project has
   `deletion_policy = "PREVENT"` and the bucket has `prevent_destroy = true`.
   `terraform destroy` in `envs/dev` cannot touch either.
4. **Images are tagged with the git commit.** `infra/deploy.sh` builds both
   images for `linux/amd64`, pushes them, and passes the tag to Terraform as
   `image_tag`. A working tree with uncommitted changes gets a `-dirty-<time>`
   suffix, so a tag never claims to be a commit it is not.
5. **Access is decided by IAM, not by the network.** Both services accept
   traffic from the internet. The orchestrator grants `roles/run.invoker` to
   `allUsers`. The gateway grants it to nobody, so every call needs a Google
   identity token from a principal that holds the role.
6. **One service account per service, with no roles.** Later lessons grant
   each one only what it needs.

## Consequences

- Deploying dev is one command, `infra/deploy.sh`, which meets the deployment
  half of NFR-18 for dev. Rollback is the same command run from an older commit.
- The dev environment can be destroyed and rebuilt freely. The bootstrap root
  cannot be rebuilt from nothing in one command: it needs the local-state first
  apply and the migration, and a deleted project ID cannot be reused for 30 days.
- The bucket name appears as a literal in three places (`bootstrap/backend.tf`,
  `envs/dev/versions.tf`, `envs/dev/main.tf`), because a backend block cannot
  use variables.
- The orchestrator cannot call the gateway yet. The invoker binding is added
  with caller identity in lesson 8.
- Deploys run from a developer's machine with that developer's credentials.
  Moving this to CI, and adding the prod environment, is lesson 35.
- CI does not yet check Terraform formatting or validity.

## Alternatives considered

- **One root for everything.** Simpler, but a mistaken `terraform destroy`
  would try to remove the project and the state bucket along with the services.
- **Create the state bucket by hand.** Avoids the state migration, but breaks
  NFR-17 on the first resource.
- **Tag images `latest`.** Terraform would see no change between deploys and
  would not roll out a new revision, and there would be no record of what is
  running.