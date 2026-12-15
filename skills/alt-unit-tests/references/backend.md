# Backend unit tests

This file and the files in `examples/` are examples. The project may use other technologies. Use these files as a reference: apply the same practices with the project's language and test libraries.

Naming and placement here are defaults: the names of test classes, test methods, builders, and their variables, and the folders that tests and builders live in. When the project defines its own test naming or placement, follow the project.

1. Test user flows first.
   - Start with tests for the user flow, and name the test class after that flow, using a readable flow phrase in PascalCase.
   - Good: `AppointmentBookingTests`, `AppointmentReadingTests`, `CancellingAppointmentTests`, `VaccinationRecordingTests`.
   - A user flow test calls the endpoint handler and checks what the caller sees. For example, `AppointmentBookingTests` tests the flow of `BookAppointmentHandler`, so `Appointment` and the services the handler calls without mocks need no separate tests.

2. Put every test class in the test folder that mirrors the folder of the code it tests.

3. Use builder patterns to keep tests readable.
   - Use a private `TestBuilder` class inside the test class, one instance per test, to configure mocks and build the system under test. Example: [AppointmentReadingTests.java](examples/AppointmentReadingTests.java).
   - Name the variable that holds the `TestBuilder` `testBuilder`: `var testBuilder = new TestBuilder()`.
   - Use separate shared builders for entities, in a `builders` folder in the test sources. Example: [AppointmentBuilder.java](examples/AppointmentBuilder.java).
   - When a test asserts on what the code under test passed to a mock, the `TestBuilder` records it in a field, and the test reads that field. Do not capture the arguments in the test body.
     ```java
     // In the TestBuilder
     public @Nullable ReminderDto sentReminder;

     public BookAppointmentHandler build() {
         doAnswer(invocation -> {
             sentReminder = invocation.getArgument(0);
             return null;
         }).when(reminderSender).send(any(ReminderDto.class));
         return new BookAppointmentHandler(reminderSender);
     }

     // In the test
     var sentReminder = Objects.requireNonNull(testBuilder.sentReminder);
     assertThat(sentReminder.petName()).isEqualTo(petName);
     ```

4. Write test method names in camelCase:
   - Good: `roomShouldBeAssignedIfAppointmentIsConfirmed`.
   - Good: `cancellationShouldBeAllowedIfAppointmentIsRequested`.
   - Good: `appointmentDataShouldBeReturnedIfAppointmentIsConfirmed`.
   - Good: `errorShouldBeReturnedIfDoseCountIsMoreThan3`.
   - Good: `errorShouldBeReturnedIfAppointmentDoesNotExist`.

5. When cases differ only in data, write one parameterized test with a table of literal rows. Do not set a custom display name for the cases. Let the test framework convert the parameter types, such as times, durations, enums, and numbers, rather than parsing strings in the test.

   ```java
   @ParameterizedTest
   @CsvSource({
           "2026-01-31T00:00:00Z, 2026-01-30T23:59:59Z"
   })
   void appointmentShouldBeCancellableIfCancelledBeforeItStarts(Instant startsAt, Instant now) {
       var appointment = new AppointmentBuilder()
               .withStartsAt(startsAt)
               .build();

       var isCancellable = appointment.isCancellable(now);

       assertThat(isCancellable).isTrue();
   }
   ```
