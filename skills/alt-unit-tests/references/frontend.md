# Frontend unit tests

This file and the files in `examples/` are examples. The project may use other technologies. Use these files as a reference: apply the same practices with the project's language and test libraries.

Naming and placement here are defaults: the names of test files, test groups, tests, and builders, and the folders that tests and shared builders live in. When the project defines its own test naming or placement, follow the project.

1. Test flows at the public functions and hooks of modules that hold logic, not at components.
   - A flow test calls the exported function the app calls and checks what the caller sees. Example: a test that writes a value to local storage and reads the appointment draft covers the storage parser too.
   - Let in-memory browser APIs run for real, such as local storage, files, and URL parsing. Clear local storage before each test.
   - Test a custom React hook that holds logic as a flow. Render it with the test library's hook renderer, call the functions it returns inside the library's act helper, and wait for async results. Assert on what the hook returns and on what it causes at a boundary: an API call, a navigation, stored data.
   - For a hook that uses a data-fetching cache, give each test its own new cache, with retries off.
   - Components are not unit-tested.

2. Write one test file per module, next to it: `foo.ts` → `foo.test.ts`. Inside it, write one test group per flow, named as a readable phrase: `describe('adding a treatment to the appointment draft')`.

3. Prefer running your own code for real, and mock the boundaries: the API client, router hooks, the clock, random ids, object URLs, and other browser APIs. Mock your own module when running it for real makes the test hard to set up or unreliable.
Spy on the console only to silence expected log output. Logs are not behavior.

4. Build test data with builders.
   - A builder is a `create<Type>(overrides)` function. It returns a complete, valid object of the production type. Its defaults are fixed literals, and overrides replace them. A test passes only the values it cares about.
   - When fields depend on each other (a total computed from items) or the object has named states, write a builder class instead. Give it chained `with*` methods that set values, `as*` methods that put the object in a named state, and a `build()` that computes the dependent fields and returns the object. Example: [appointment-response-builder.ts](examples/appointment-response-builder.ts).
   - Keep a builder in the test file while only that file uses it. When a second test file needs it, move it into a shared `builders` folder in the test sources.

   ```ts
   // appointment-draft-updater.test.ts
   const createDraftItem = (
     overrides: Partial<DraftItem> = {},
   ): DraftItem => ({
     id: 'vaccine-1',
     type: AppointmentItemType.VACCINE,
     doses: [{ petSize: PetSize.LARGE, quantity: 1 }],
     ...overrides,
   })

   describe('removing a dose from the appointment draft', () => {
     it('item should be removed if its last dose is removed', () => {
       const removedItem = createDraftItem({ id: 'vaccine-1' })
       const keptItem = createDraftItem({ id: 'checkup-1', type: AppointmentItemType.CHECKUP })

       const currentDraftItems = [removedItem, keptItem]

       const result = removeItemDose(currentDraftItems, {
         id: removedItem.id,
         type: removedItem.type,
         petSize: PetSize.LARGE,
       })

       expect(result).toEqual([keptItem])
     })
   })
   ```

5. When cases differ only in data, write one parameterized test with a table of object rows, each with a `name` that goes into the test title. Give each case its own row or its own test, never two cases in one test.

   ```ts
   it.each([
     { name: 'value is not JSON', storedValue: '{not json' },
     { name: 'value is not an array', storedValue: '{"id":"vaccine-1"}' },
   ])('error should be returned if $name', ({ storedValue }) => {
     expect(parseItemsFromLocalStorageString(storedValue)).toMatchObject({ isSuccess: false })
   })
   ```

6. Assert the values the test is about.
   - Compare the whole result with deep equality when it is small or the test is about its full shape. Otherwise check only the relevant fields with a partial match.
   - For a failure, assert the error type, code, or failed result. Assert the exact message only when users see it.
   - Assert reference identity only when callers depend on it, for example UI state that skips a re-render when it gets the same reference.

7. Write test names as plain lowercase phrases:
   - Good: `'appointment should be returned if it belongs to the current user'`.
   - Good: `'error should be returned if appointment does not exist'`.
   - Good: `'item should be removed if its last dose is removed'`.
