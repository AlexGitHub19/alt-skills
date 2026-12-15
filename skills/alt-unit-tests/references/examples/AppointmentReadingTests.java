package com.clinic.endpoints.appointments.getAppointment;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

import org.junit.jupiter.api.Test;

import com.clinic.builders.AppointmentBuilder;
import com.clinic.builders.UserBuilder;
import com.clinic.builders.VaccineBuilder;
import com.clinic.endpoints.appointments.getAppointment.dtos.response.GetAppointmentItemResponse;
import com.clinic.entities.PetSize;
import com.clinic.entities.appointments.Appointment;
import com.clinic.entities.appointments.AppointmentItemType;
import com.clinic.entities.appointments.AppointmentStatus;
import com.clinic.entities.appointments.PriceCurrency;
import com.clinic.entities.appointments.dtos.IPrice;
import com.clinic.entities.appointments.dtos.ITreatment;
import com.clinic.errorHandling.ErrorCode;
import com.clinic.repository.appointments.AppointmentRepository;
import com.clinic.shared.services.currentUser.ICurrentUserService;
import com.clinic.shared.services.currentUser.dtos.CurrentUser;

class AppointmentReadingTests {

    @Test
    void appointmentDataShouldBeReturnedIfAppointmentIsConfirmed() {
        var user = new UserBuilder().build();
        var vaccine = new VaccineBuilder().build();
        var createdAt = Instant.parse("2026-11-03T12:00:00Z");
        var petSize = PetSize.LARGE;
        var priceUsdCents = 1500;
        var doses = 3;

        var appointment = new AppointmentBuilder()
                .withUser(user)
                .withItem(petSize, new ITreatment.Vaccine(vaccine), new IPrice.UsdCents(priceUsdCents), doses)
                .withCreatedAt(createdAt)
                .asConfirmed()
                .build();

        var sut = new TestBuilder()
                .withCurrentUser(user.getId())
                .withAppointment(appointment)
                .build();

        var result = sut.handle(appointment.getId());

        assertThat(result.isSuccess()).isTrue();
        var response = result.value();
        assertThat(response.status()).isEqualTo(AppointmentStatus.CONFIRMED);
        assertThat(response.total()).isEqualTo(appointment.getTotalUsdCents());
        assertThat(response.currency()).isEqualTo(PriceCurrency.USD_CENTS);
        assertThat(response.createdAt()).isEqualTo(createdAt);
        assertThat(response.roomId()).isEqualTo(appointment.getRoomId());
        assertThat(response.items()).containsExactly(new GetAppointmentItemResponse(
                vaccine.getId(),
                AppointmentItemType.VACCINE,
                petSize,
                doses,
                priceUsdCents));
    }

    @Test
    void errorShouldBeReturnedIfAppointmentBelongsToAnotherUser() {
        var ownerUser = new UserBuilder().build();
        var appointment = new AppointmentBuilder()
                .withUser(ownerUser)
                .build();

        var currentUser = new UserBuilder().build();

        var sut = new TestBuilder()
                .withCurrentUser(currentUser.getId())
                .withAppointment(appointment)
                .build();

        var result = sut.handle(appointment.getId());

        assertThat(result.isFailed()).isTrue();
        assertThat(result.error().getErrorCode()).isEqualTo(ErrorCode.APPOINTMENT_NOT_FOUND);
    }

    private class TestBuilder {
        private final AppointmentRepository appointmentRepository = mock(AppointmentRepository.class);
        private final ICurrentUserService currentUserService = mock(ICurrentUserService.class);

        public GetAppointmentHandler build() {
            return new GetAppointmentHandler(currentUserService, appointmentRepository);
        }

        public TestBuilder withAppointment(Appointment appointment) {
            when(appointmentRepository.findById(appointment.getId())).thenReturn(Optional.of(appointment));
            return this;
        }

        public TestBuilder withCurrentUser(UUID userId) {
            when(currentUserService.get())
                    .thenReturn(new CurrentUser("auth_123", userId, "user@example.com"));
            return this;
        }
    }
}
