export class AppointmentResponseBuilder {
  private id = 'apt-7k3fq9p2'
  private status = AppointmentStatus.REQUESTED
  private roomId: string | undefined = undefined
  private createdAt = new Date('2026-01-15T10:00:00Z')
  private readonly items: GetAppointmentItemResponse[] = []

  withId(id: string): this {
    this.id = id
    return this
  }

  withItem(overrides: Partial<GetAppointmentItemResponse> = {}): this {
    this.items.push(createAppointmentItem(overrides))
    return this
  }

  withCreatedAt(createdAt: Date): this {
    this.createdAt = createdAt
    return this
  }

  asConfirmed(): this {
    this.status = AppointmentStatus.CONFIRMED
    this.roomId = 'room-3'
    return this
  }

  asCanceled(): this {
    this.status = AppointmentStatus.CANCELED
    this.roomId = 'room-3'
    return this
  }

  build(): GetAppointmentResponse {
    const items = this.items.length > 0 ? this.items : [createAppointmentItem()]

    return {
      id: this.id,
      status: this.status,
      roomId: this.roomId,
      createdAt: this.createdAt,
      currency: PriceCurrency.USD_CENTS,
      items,
      total: items.reduce((sum, item) => sum + item.price * item.doses, 0),
    }
  }
}

const createAppointmentItem = (
  overrides: Partial<GetAppointmentItemResponse> = {},
): GetAppointmentItemResponse => ({
  treatmentId: 'vaccine-1',
  type: AppointmentItemType.VACCINE,
  petSize: PetSize.LARGE,
  doses: 1,
  price: 1000,
  ...overrides,
})

// Usage in a test:
//   const appointment = new AppointmentResponseBuilder()
//     .withItem({ price: 1500, doses: 2 })
//     .asConfirmed()
//     .build()
