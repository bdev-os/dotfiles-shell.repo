#!/usr/bin/env bash
# ==============================================================================
#  ⚡ 50-NODE-FRAMEWORKS — NPM, PNPM, VITE, ASTRO Y NEXT.JS
# ==============================================================================

# npm
alias ni='npm install'
alias nr='npm run'
alias nrd='npm run dev'
alias nrb='npm run build'

# pnpm
alias p='pnpm'
alias pi='pnpm install'
alias pa='pnpm add'
alias pad='pnpm add -D'
alias pag='pnpm add -g'
alias prm='pnpm remove'
alias pup='pnpm update'
alias pupi='pnpm update -i --latest'
alias pr='pnpm run'
alias pd='pnpm dev'
alias pb='pnpm build'
alias pt='pnpm test'
alias pl='pnpm lint'
alias px='pnpm dlx'
alias pclean='pnpm store prune'
alias pab='pnpm approve-builds'

# Vite
vite() { npx vite "$@"; }
alias vited='npx vite dev'
alias viteb='npx vite build'
alias vitep='npx vite preview'

# Astro
astro() { npx astro "$@"; }
alias astrod='npx astro dev'
alias astrob='npx astro build'
alias astrop='npx astro preview'
alias astroc='npm create astro@latest'

# Next.js
next() { npx next "$@"; }
alias nextd='npx next dev'
alias nextb='npx next build'
alias nexts='npx next start'
alias nextc='npx create-next-app@latest'
