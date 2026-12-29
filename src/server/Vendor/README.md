ProfileStore is bundled unmodified from MadStudioRoblox/ProfileStore, revision
45c9847cbcf1fc260369c50eb335aba7c35aecdd. See ProfileStore.LICENSE (Apache-2.0).

DataService uses ProfileStore.Mock in Studio; production retains the existing
DataStore envelope and session locks. A live migration requires a separate
cutover with old servers drained and a persistence/receipt integration test.
