# check blocks run after every plan and apply and emit a warning (without blocking) when an
# invariant is violated.

# Past its end of life date an image definition still works, but users are told not to use it. Warn
# in the plan so the date gets moved or the image retired on purpose.
check "image_definitions_within_end_of_life" {
  assert {
    condition = alltrue([
      for image in values(var.images) :
      image.end_of_life_date == null || timecmp(coalesce(image.end_of_life_date, plantimestamp()), plantimestamp()) > 0
    ])
    error_message = "One or more image definitions are past their end_of_life_date."
  }
}
