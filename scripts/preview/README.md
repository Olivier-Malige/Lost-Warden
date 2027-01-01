# Web preview

Every push to `master` builds the web version and publishes it on the maintainer's VPS (`.github/workflows/preview.yml`), so testers can play it before a release tag ships to itch.io.

- The title screen shows the commit, for example `ALPHA-12-PREVIEW-1A2B3C4`.
- Preview builds send the same anonymous analytics as releases, with `distribution = preview` on every event. They need the `POSTHOG_API_KEY` secret, shared with the release workflow.
- To preview another branch, run the **Web preview** workflow by hand and pick the branch. The next push to `master` replaces it.
- Without the secrets below, the workflow only builds and deploys nothing.

## Setup

1. Point the preview domain at the VPS with a DNS `A` record.
2. On the VPS, run `sudo bash setup_vps.sh preview.example.com` (add the SSH port if it is not 22). It creates a user limited to the preview folder and prints the values for the next step.
3. Add those values in GitHub, under Settings > Secrets and variables > Actions.
4. Install the site config: `nginx.conf` or `Caddyfile`, depending on the web server.
5. Run the **Web preview** workflow by hand and open the domain.
