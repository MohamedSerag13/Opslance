## Direction
Two conditions must be true for the same client. Think about how a policy says "and" and how it says "or".

## Resource
In `ingress.from`, one list entry can contain a `namespaceSelector` and a `podSelector` together. `policyTypes` decides which directions the policy controls.

## Near-solution
Select `app: ledger` and use only the policy type `Ingress`. Write one `from` entry that has both `namespaceSelector` (`team: desk`) and `podSelector` (`role: teller`), without a second dash, and one `ports` entry for TCP 80.
