import { Controller } from "@hotwired/stimulus"

export default class extends Controller {
  static targets = ["product", "quantity", "phone", "lockState", "readyState", "cartLines", "total", "quantityInput", "cashReceived", "change", "cashHint", "checkoutButton", "reviewState", "paymentState", "confirmOrderButton", "quantityButton", "clearButton", "cashMethod", "pixMethod", "debitMethod", "creditMethod", "cashPayment", "pixPayment", "cardPayment", "pixButton", "paymentMethodInput", "cardStartButton", "cardConfirmation", "cardConfirmButton", "cardChargeTotal", "cardInstructions", "customerPaymentTitle", "customerPaymentIcon", "customerPaymentTotal", "customerPaymentMessage", "showcase", "productStage", "checkoutPanel", "pricingBreakdown", "subtotal", "promotionDiscount", "manualDiscount", "manualDiscountRow", "promotionList", "finalTotalInput", "discountReason", "removeDiscount", "discountValidation"]
  static values = {
    locale: String, currency: String, displayOnly: Boolean,
    brownieTiers: Array,
    comboEnabled: Boolean, comboPrice: Number,
    targetPromoEnabled: Boolean, targetPromoQuantity: Number, targetPromoPrice: Number,
    comboLabel: String, targetPromoLabel: String
  }

  connect() {
    this.cart = new Map()
    this.totalCents = 0
    this.itemCount = 0
    this.orderConfirmed = false
    this.paymentMethod = "pix"
    this.cardChargeStarted = false
    this.submitting = false
    this.showcaseActive = this.displayOnlyValue
    this.displayChannel = new BroadcastChannel("christmas-fair-cart")
    this.displayChannel.onmessage = ({ data }) => this.receiveDisplayMessage(data)
    this.render()
    if (this.displayOnlyValue) this.displayChannel.postMessage({ type: "request_state" })
  }

  disconnect() {
    this.displayChannel?.close()
    window.clearTimeout(this.showcaseTimer)
  }

  add(event) {
    if (this.orderConfirmed) return

    const product = this.productFor(event.currentTarget.dataset.code)
    if (!product) return

    const current = this.cart.get(product.code) || 0
    if (current >= product.available) {
      this.pulse(product.element)
      return
    }

    this.clearManualInputs()
    this.cart.set(product.code, current + 1)
    this.render()
  }

  remove(event) {
    if (this.orderConfirmed) return

    const code = event.currentTarget.dataset.code
    const current = this.cart.get(code) || 0
    this.clearManualInputs()
    if (current <= 1) this.cart.delete(code)
    else this.cart.set(code, current - 1)
    this.render()
  }

  clear() {
    if (this.orderConfirmed) return

    this.cart.clear()
    this.cashReceivedTarget.value = ""
    this.clearManualInputs()
    this.render()
  }

  cashChanged() {
    this.updateCashState()
    this.broadcastState()
  }

  receiveDisplayMessage(data) {
    if (!this.displayOnlyValue && data.type === "request_state") {
      this.broadcastState()
      return
    }
    if (!this.displayOnlyValue || data.type !== "cart_state") return

    this.cart = new Map(Object.entries(data.cart).map(([code, quantity]) => [code, Number(quantity)]))
    this.orderConfirmed = data.orderConfirmed
    this.paymentMethod = data.paymentMethod
    this.cardChargeStarted = data.cardChargeStarted
    this.finalTotalInputTarget.value = data.finalTotalBrl || ""
    this.discountReasonTarget.value = data.discountReason || ""
    this.submitting = false
    const hasItems = Array.from(this.cart.values()).some((quantity) => quantity > 0)
    const enteringOrder = this.showcaseActive && hasItems
    if (hasItems) {
      window.clearTimeout(this.showcaseTimer)
      this.showcaseActive = false
    } else if (data.returnToShowcase) {
      window.clearTimeout(this.showcaseTimer)
      this.showcaseActive = true
    } else if (!this.showcaseActive) {
      this.scheduleShowcase()
    }
    this.render()
    if (enteringOrder) this.scrollCustomerToSummary()
    if (data.returnToShowcase) this.scrollCustomerToTop()
  }

  broadcastState(returnToShowcase = false) {
    if (this.displayOnlyValue || !this.displayChannel) return

    this.displayChannel.postMessage({
      type: "cart_state",
      cart: Object.fromEntries(this.cart),
      orderConfirmed: this.orderConfirmed,
      paymentMethod: this.paymentMethod,
      cardChargeStarted: this.cardChargeStarted,
      finalTotalBrl: this.finalTotalInputTarget.value,
      discountReason: this.discountReasonTarget.value,
      returnToShowcase
    })
  }

  confirmOrder() {
    if (this.itemCount === 0 || !this.pricingValid) return

    this.orderConfirmed = true
    this.renderConfirmationState()
    if (this.paymentMethod === "cash") this.cashReceivedTarget.focus()
    this.broadcastState()
  }

  editOrder() {
    this.orderConfirmed = false
    this.cashReceivedTarget.value = ""
    this.paymentMethod = "pix"
    this.cardChargeStarted = false
    this.submitting = false
    this.clearManualInputs()
    this.render()
  }

  cancelOrder(event) {
    const message = event.currentTarget.dataset.confirmMessage
    if (message && !window.confirm(message)) return

    this.cart.clear()
    this.orderConfirmed = false
    this.paymentMethod = "pix"
    this.cardChargeStarted = false
    this.submitting = false
    this.cashReceivedTarget.value = ""
    this.clearManualInputs()
    this.render()
    this.broadcastState(true)
  }

  scheduleShowcase() {
    window.clearTimeout(this.showcaseTimer)
    this.showcaseTimer = window.setTimeout(() => {
      this.showcaseActive = true
      this.renderShowcaseMode()
    }, 45000)
  }

  renderShowcaseMode() {
    if (!this.displayOnlyValue || !this.hasShowcaseTarget) return

    this.showcaseTarget.hidden = !this.showcaseActive
    this.productStageTarget.hidden = this.showcaseActive
    this.checkoutPanelTarget.hidden = this.showcaseActive
    this.element.classList.toggle("showcase-active", this.showcaseActive)
  }

  scrollCustomerToSummary() {
    window.requestAnimationFrame(() => {
      this.element.querySelector(".order-checkout-card")?.scrollIntoView({ behavior: "smooth", block: "start" })
    })
  }

  scrollCustomerToTop() {
    window.requestAnimationFrame(() => window.scrollTo({ top: 0, behavior: "smooth" }))
  }

  submitCheckout(event) {
    if (!this.orderConfirmed || this.submitting) {
      event.preventDefault()
      return
    }

    if (this.paymentMethod === "pix") {
      this.submitting = true
      this.pixButtonTarget.textContent = this.pixButtonTarget.dataset.submittingLabel
      this.pixButtonTarget.setAttribute("aria-disabled", "true")
      return
    }

    if (this.paymentMethod.startsWith("card_")) {
      if (!this.cardChargeStarted) {
        event.preventDefault()
        return
      }

      this.submitting = true
      this.cardConfirmButtonTarget.disabled = true
      this.cardConfirmButtonTarget.textContent = this.cardConfirmButtonTarget.dataset.submittingLabel
      return
    }

    if (this.checkoutButtonTarget.disabled) {
      event.preventDefault()
      return
    }

    this.submitting = true
    this.checkoutButtonTarget.disabled = true
    this.checkoutButtonTarget.value = this.checkoutButtonTarget.dataset.submittingLabel
  }

  selectCash() {
    this.paymentMethod = "cash"
    this.cardChargeStarted = false
    this.renderPaymentMethod()
    this.cashReceivedTarget.focus()
    this.broadcastState()
  }

  selectPix() {
    this.paymentMethod = "pix"
    this.cardChargeStarted = false
    this.renderPaymentMethod()
    this.broadcastState()
  }

  selectDebit() {
    this.selectCard("card_debit")
  }

  selectCredit() {
    this.selectCard("card_credit")
  }

  selectCard(method) {
    this.paymentMethod = method
    this.cardChargeStarted = false
    this.renderPaymentMethod()
    this.broadcastState()
  }

  startCardPayment() {
    if (!this.orderConfirmed || !this.paymentMethod.startsWith("card_")) return

    this.cardChargeStarted = true
    this.renderPaymentMethod()
    this.broadcastState()
  }

  manualTotalChanged() {
    this.render()
  }

  removeManualDiscount() {
    this.clearManualInputs()
    this.render()
  }

  render() {
    let subtotal = 0
    let itemCount = 0
    this.cartLinesTarget.replaceChildren()

    this.productTargets.forEach((element) => {
      const product = this.readProduct(element)
      const quantity = this.cart.get(product.code) || 0
      const projectedStock = product.stock - (quantity * product.serving)
      subtotal += product.price * quantity
      itemCount += quantity

      this.quantityTargets.filter((target) => target.dataset.code === product.code).forEach((target) => { target.value = quantity; target.textContent = quantity })
      this.renderProductStock(product, projectedStock, quantity)

      if (quantity > 0) this.appendLine(product, quantity)
    })

    if (itemCount === 0) this.appendEmptyLine()

    const pricing = this.calculatePricing(subtotal)
    this.totalCents = pricing.total
    this.pricingValid = pricing.valid
    this.itemCount = itemCount
    if (itemCount === 0) this.orderConfirmed = false
    this.quantityInputTargets.forEach((input) => { input.value = this.cart.get(input.dataset.code) || 0 })

    const unlocked = this.orderConfirmed
    this.phoneTarget.classList.toggle("is-locked", !unlocked)
    this.lockStateTarget.hidden = unlocked
    this.readyStateTarget.hidden = !unlocked
    this.totalTarget.textContent = this.money(pricing.total)
    this.cardChargeTotalTarget.textContent = this.money(pricing.total)
    this.customerPaymentTotalTarget.textContent = this.money(pricing.total)
    this.subtotalTarget.textContent = this.money(pricing.subtotal)
    this.promotionDiscountTarget.textContent = `- ${this.money(pricing.promotionDiscount)}`
    this.manualDiscountTarget.textContent = `- ${this.money(pricing.manualDiscount)}`
    this.manualDiscountRowTarget.hidden = pricing.manualDiscount === 0
    this.pricingBreakdownTarget.hidden = itemCount === 0
    this.removeDiscountTarget.hidden = pricing.manualDiscount === 0 && this.finalTotalInputTarget.value.trim() === ""
    this.renderPromotions(pricing.promotions)
    this.renderConfirmationState()
    this.updateCashState()
    this.renderShowcaseMode()
    this.broadcastState()
  }

  renderConfirmationState() {
    this.reviewStateTarget.hidden = this.orderConfirmed
    this.paymentStateTarget.hidden = !this.orderConfirmed
    this.quantityButtonTargets.forEach((button) => {
      button.disabled = this.orderConfirmed || (button.dataset.action.includes("#add") && Number(this.cart.get(button.dataset.code) || 0) >= this.productFor(button.dataset.code).available)
    })
    this.clearButtonTarget.disabled = this.orderConfirmed
    this.confirmOrderButtonTarget.disabled = this.itemCount === 0 || !this.pricingValid
    this.renderPaymentMethod()
    this.element.classList.toggle("order-confirmed", this.orderConfirmed)
  }

  renderPaymentMethod() {
    const cardActive = this.paymentMethod.startsWith("card_")
    this.cashPaymentTarget.hidden = this.paymentMethod !== "cash"
    this.pixPaymentTarget.hidden = this.paymentMethod !== "pix"
    this.cardPaymentTarget.hidden = !cardActive
    this.cashMethodTarget.classList.toggle("selected", this.paymentMethod === "cash")
    this.pixMethodTarget.classList.toggle("selected", this.paymentMethod === "pix")
    this.debitMethodTarget.classList.toggle("selected", this.paymentMethod === "card_debit")
    this.creditMethodTarget.classList.toggle("selected", this.paymentMethod === "card_credit")
    this.paymentMethodInputTarget.value = this.paymentMethod
    this.cardStartButtonTarget.hidden = this.cardChargeStarted
    this.cardConfirmationTarget.hidden = !this.cardChargeStarted
    const customerReady = this.orderConfirmed
    this.phoneTarget.classList.toggle("is-locked", !customerReady)
    this.lockStateTarget.hidden = customerReady
    this.readyStateTarget.hidden = !customerReady
    this.renderCustomerPayment()
  }

  renderCustomerPayment() {
    const content = this.readyStateTarget.dataset
    const labels = {
      pix: [content.pixTitle, "◇", content.pixMessage],
      cash: [content.cashTitle, "R$", content.cashMessage],
      card_debit: [content.debitTitle, ")))", content.cardMessage],
      card_credit: [content.creditTitle, ")))", content.cardMessage]
    }
    const [title, icon, message] = labels[this.paymentMethod] || labels.pix
    this.customerPaymentTitleTarget.textContent = title
    this.customerPaymentIconTarget.textContent = icon
    this.customerPaymentMessageTarget.textContent = message
  }

  updateCashState() {
    const normalized = this.cashReceivedTarget.value.replace(",", ".")
    const receivedCents = Math.round((Number(normalized) || 0) * 100)
    const enough = this.orderConfirmed && this.itemCount > 0 && receivedCents >= this.totalCents
    const change = enough ? receivedCents - this.totalCents : 0

    this.changeTarget.textContent = this.money(change)
    this.checkoutButtonTarget.disabled = !enough
    this.cashHintTarget.textContent = enough ? this.cashHintTarget.dataset.ready : this.cashHintTarget.dataset.waiting
    this.cashHintTarget.classList.toggle("is-ready", enough)
  }

  renderProductStock(product, projectedStock, quantity) {
    product.element.classList.toggle("has-selection", quantity > 0)
    const fill = product.element.querySelector("[data-cart-fill]")
    if (fill) {
      const percentage = product.capacity > 0 ? Math.max(0, Math.min(100, projectedStock / product.capacity * 100)) : 0
      fill.style.height = `${percentage}%`
    }

    const pieces = [...product.element.querySelectorAll(".stock-piece")]
    const projectedServings = Math.floor(projectedStock / product.serving)
    pieces.forEach((piece, index) => piece.classList.toggle("is-reserved", index >= projectedServings))

    const stockLabel = product.element.querySelector("[data-cart-stock-label]")
    if (stockLabel) stockLabel.textContent = product.unit === "ml" ? this.volume(projectedStock) : this.units(projectedStock)

    const targetCounter = product.element.querySelector("[data-cart-stock-counter]")
    if (targetCounter) targetCounter.textContent = targetCounter.dataset.template.replace("__AVAILABLE__", projectedServings)

    const availableLabel = product.element.querySelector("[data-cart-available-label]")
    if (availableLabel) availableLabel.textContent = availableLabel.dataset.template.replace("__AVAILABLE__", projectedServings)
  }

  // Same cheapest mix of brownie tiers as Pricing::CalculateOrder on the server.
  brownieTierPacks(available, unitPrice) {
    const tiers = this.brownieTiersValue.filter((tier) => tier.quantity > 1 && tier.price > 0 && tier.price < unitPrice * tier.quantity)
    if (available <= 0 || tiers.length === 0) return []

    const best = [{ cost: 0, packs: tiers.map(() => 0) }]
    for (let count = 1; count <= available; count += 1) {
      let candidate = { cost: best[count - 1].cost + unitPrice, packs: best[count - 1].packs }
      tiers.forEach((tier, index) => {
        if (tier.quantity > count) return
        const previous = best[count - tier.quantity]
        if (previous.cost + tier.price < candidate.cost) {
          const packs = [...previous.packs]
          packs[index] += 1
          candidate = { cost: previous.cost + tier.price, packs }
        }
      })
      best.push(candidate)
    }

    return tiers.map((tier, index) => ({ tier, packs: best[available].packs[index] })).filter(({ packs }) => packs > 0)
  }

  calculatePricing(subtotal) {
    const brownie = this.productFor("brownie")
    const chocolate = this.productFor("hot_chocolate")
    const target = this.productFor("fishing")
    const brownieQuantity = this.cart.get("brownie") || 0
    const chocolateQuantity = this.cart.get("hot_chocolate") || 0
    const targetQuantity = this.cart.get("fishing") || 0
    const maxCombos = this.comboEnabledValue && this.comboPriceValue > 0 ? Math.min(brownieQuantity, chocolateQuantity) : 0
    let best = { total: subtotal, promotions: [] }

    for (let combos = 0; combos <= maxCombos; combos += 1) {
      let total = subtotal
      const promotions = []

      if (combos > 0 && brownie && chocolate) {
        const normal = combos * (brownie.price + chocolate.price)
        const promotional = combos * this.comboPriceValue
        if (promotional < normal) {
          total -= normal - promotional
          promotions.push({ label: this.comboLabelValue, count: combos, discount: normal - promotional })
        }
      }

      if (brownie) {
        this.brownieTierPacks(brownieQuantity - combos, brownie.price).forEach(({ tier, packs }) => {
          const discount = packs * ((brownie.price * tier.quantity) - tier.price)
          total -= discount
          promotions.push({ label: tier.label, count: packs, discount })
        })
      }

      if (this.targetPromoEnabledValue && target && this.targetPromoQuantityValue > 1) {
        const packs = Math.floor(targetQuantity / this.targetPromoQuantityValue)
        const discount = packs * ((target.price * this.targetPromoQuantityValue) - this.targetPromoPriceValue)
        if (packs > 0 && discount > 0) {
          total -= discount
          promotions.push({ label: this.targetPromoLabelValue, count: packs, discount })
        }
      }

      if (total < best.total) best = { total, promotions }
    }

    const promotionalTotal = best.total
    const rawFinal = this.finalTotalInputTarget.value.trim()
    let finalTotal = promotionalTotal
    let valid = true
    let validationMessage = ""

    if (rawFinal !== "") {
      const parsed = this.parseMoney(rawFinal)
      if (parsed <= 0 || parsed > promotionalTotal) {
        valid = false
        validationMessage = this.discountValidationTarget.dataset.invalidTotal
      } else {
        finalTotal = parsed
        if (parsed < promotionalTotal && this.discountReasonTarget.value.trim() === "") {
          valid = false
          validationMessage = this.discountValidationTarget.dataset.reasonRequired
        }
      }
    }

    this.discountValidationTarget.textContent = validationMessage
    this.discountValidationTarget.classList.toggle("has-error", !valid)
    return {
      subtotal,
      promotionDiscount: subtotal - promotionalTotal,
      manualDiscount: promotionalTotal - finalTotal,
      total: valid ? finalTotal : promotionalTotal,
      promotions: best.promotions,
      valid
    }
  }

  renderPromotions(promotions) {
    this.promotionListTarget.replaceChildren()
    promotions.forEach((promotion) => {
      const row = document.createElement("span")
      row.textContent = `${promotion.label}${promotion.count > 1 ? ` ×${promotion.count}` : ""}: - ${this.money(promotion.discount)}`
      this.promotionListTarget.append(row)
    })
  }

  clearManualInputs() {
    this.finalTotalInputTarget.value = ""
    this.discountReasonTarget.value = ""
  }

  parseMoney(value) {
    const normalized = value.replace(/\s/g, "").replace(",", ".")
    return Math.round((Number(normalized) || 0) * 100)
  }

  appendLine(product, quantity) {
    const row = document.createElement("div")
    const label = document.createElement("span")
    const price = document.createElement("strong")
    label.textContent = `${quantity}× ${product.name}`
    price.textContent = this.money(product.price * quantity)
    row.append(label, price)
    this.cartLinesTarget.append(row)
  }

  appendEmptyLine() {
    const message = document.createElement("p")
    message.textContent = this.cartLinesTarget.dataset.emptyMessage
    this.cartLinesTarget.append(message)
  }

  productFor(code) {
    const element = this.productTargets.find((candidate) => candidate.dataset.code === code)
    return element ? this.readProduct(element) : null
  }

  readProduct(element) {
    return {
      element,
      code: element.dataset.code,
      name: element.dataset.name,
      price: Number(element.dataset.price),
      stock: Number(element.dataset.stock),
      capacity: Number(element.dataset.capacity),
      serving: Number(element.dataset.serving),
      available: Number(element.dataset.available),
      unit: element.dataset.code === "hot_chocolate" ? "ml" : "unit"
    }
  }

  money(cents) {
    return new Intl.NumberFormat(this.localeValue, { style: "currency", currency: this.currencyValue }).format(cents / 100)
  }

  volume(amount) {
    if (amount >= 1000) return `${new Intl.NumberFormat(this.localeValue, { maximumFractionDigits: 3 }).format(amount / 1000)} L`
    return `${amount} ml`
  }

  units(amount) {
    if (this.localeValue === "en") return `${amount} ${amount === 1 ? "unit" : "units"}`
    return `${amount} ${amount === 1 ? "unidade" : "unidades"}`
  }

  pulse(element) {
    element.classList.remove("limit-pulse")
    void element.offsetWidth
    element.classList.add("limit-pulse")
  }
}
