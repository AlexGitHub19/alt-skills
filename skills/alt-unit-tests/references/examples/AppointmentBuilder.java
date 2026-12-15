package com.clinic.builders;

import java.time.Instant;
import java.util.ArrayList;
import java.util.List;

import org.jspecify.annotations.Nullable;
import org.springframework.test.util.ReflectionTestUtils;

import com.clinic.entities.PetSize;
import com.clinic.entities.appointments.Appointment;
import com.clinic.entities.appointments.dtos.AppointmentItemDomainDto;
import com.clinic.entities.appointments.dtos.IPrice;
import com.clinic.entities.appointments.dtos.ITreatment;
import com.clinic.entities.users.User;

public class AppointmentBuilder {
    private String id = "apt-7k3fq9p2";
    private User user = new UserBuilder().build();
    private final List<AppointmentItemDomainDto> appointmentItems = new ArrayList<>();
    private boolean isConfirmed = false;
    private @Nullable Instant createdAt = null;

    public Appointment build() {
        var items = appointmentItems.isEmpty() ? List.of(createDefaultItem()) : appointmentItems;
        var total = items.stream()
                .mapToInt(item -> ((IPrice.UsdCents) item.price()).value() * item.doses())
                .sum();

        var appointment = new Appointment(id, items, new IPrice.UsdCents(total), user);
        if (isConfirmed) {
            appointment.confirm("room-3");
        }

        if (createdAt != null) {
            ReflectionTestUtils.setField(appointment, "createdAt", createdAt);
        }

        return appointment;
    }

    public AppointmentBuilder asConfirmed() {
        this.isConfirmed = true;
        return this;
    }

    public AppointmentBuilder withId(String id) {
        this.id = id;
        return this;
    }

    public AppointmentBuilder withUser(User user) {
        this.user = user;
        return this;
    }

    public AppointmentBuilder withItem(PetSize petSize, ITreatment treatment, IPrice.UsdCents price, int doses) {
        this.appointmentItems.add(new AppointmentItemDomainDto(petSize, treatment, price, doses));
        return this;
    }

    public AppointmentBuilder withCreatedAt(Instant createdAt) {
        this.createdAt = createdAt;
        return this;
    }

    private AppointmentItemDomainDto createDefaultItem() {
        return new AppointmentItemDomainDto(
                PetSize.LARGE,
                new ITreatment.Vaccine(new VaccineBuilder().build()),
                new IPrice.UsdCents(1000),
                1);
    }
}
