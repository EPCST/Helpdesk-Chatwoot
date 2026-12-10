<script setup>
const csrfToken = document.querySelector('meta[name="csrf-token"]')?.content;
</script>

<template>
  <form method="post" action="/omniauth/microsoft_entra">
    <input type="hidden" name="authenticity_token" :value="csrfToken" />
    <button
      type="submit"
      class="inline-flex w-full items-center justify-center gap-2 rounded-md bg-n-background px-4 py-3 text-base font-medium text-n-slate-12 shadow-sm ring-1 ring-inset ring-n-container hover:bg-n-alpha-2 dark:bg-n-solid-3"
    >
      <span class="i-logos-microsoft-icon size-5" />
      {{ $t('LOGIN.OAUTH.MICROSOFT_LOGIN') }}
    </button>
  </form>
</template>
