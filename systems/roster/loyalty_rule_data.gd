class_name LoyaltyRuleData
extends Resource
## One row of the loyalty rule table (TDD §10; M10 plan E4): a recruit who holds `value` changes loyalty by
## `change` when choice tag `tag` is recorded. Authored content in `content/roster/loyalty_rules.tres`.

@export var value: StringName
@export var tag: StringName
@export var change: int = 0
