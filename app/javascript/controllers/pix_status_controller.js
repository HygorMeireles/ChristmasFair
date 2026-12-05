import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static values = { url: String }

  connect() {
    this.poll()
  }

  disconnect() {
    clearTimeout(this.timer)
  }

  async poll() {
    try {
      const response = await fetch(this.urlValue, { headers: { Accept: "application/json" } })
      if (response.ok) {
        const data = await response.json()
        if (data.redirect_url) {
          const target = new URL(data.redirect_url, window.location.origin)
          if (document.body.classList.contains("customer-display-mode")) target.searchParams.set("customer_display", "1")
          window.location.assign(target)
          return
        }
      }
    } catch (_error) {
      // A próxima consulta tenta novamente após uma falha temporária de rede.
    }

    this.timer = setTimeout(() => this.poll(), 3000)
  }
}
