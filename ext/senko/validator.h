#ifndef SENKO_VALIDATOR_H
#define SENKO_VALIDATOR_H 1

#include "ruby.h"

VALUE senko_native_type_mask(VALUE self, VALUE value);
VALUE senko_native_string_length(VALUE self, VALUE value);
VALUE senko_native_numeric_lte(VALUE self, VALUE left, VALUE right);
VALUE senko_native_numeric_lt(VALUE self, VALUE left, VALUE right);
VALUE senko_native_numeric_gte(VALUE self, VALUE left, VALUE right);
VALUE senko_native_numeric_gt(VALUE self, VALUE left, VALUE right);
VALUE senko_native_unique_array_p(VALUE self, VALUE array);

#endif
