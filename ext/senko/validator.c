#include "ruby.h"
#include <math.h>
#include "validator.h"
#include "instructions.h"

static int
senko_integer_number_p(VALUE value)
{
    switch (TYPE(value)) {
      case T_FIXNUM:
      case T_BIGNUM:
        return 1;
      case T_FLOAT: {
        double number = RFLOAT_VALUE(value);
        return isfinite(number) && floor(number) == number;
      }
      default:
        if (rb_obj_is_kind_of(value, rb_path2class("BigDecimal")) == Qtrue) {
            VALUE integer = rb_funcall(value, rb_intern2("to_i", 4), 0);
            return RTEST(rb_funcall(value, rb_intern2("==", 2), 1, integer));
        }
        return 0;
    }
}

VALUE
senko_native_type_mask(VALUE self, VALUE value)
{
    switch (TYPE(value)) {
      case T_NIL:
        return INT2NUM(SENKO_TYPE_NULL);
      case T_TRUE:
      case T_FALSE:
        return INT2NUM(SENKO_TYPE_BOOLEAN);
      case T_FIXNUM:
      case T_BIGNUM:
        return INT2NUM(SENKO_TYPE_INTEGER);
      case T_FLOAT:
        return INT2NUM(senko_integer_number_p(value) ? SENKO_TYPE_INTEGER : (SENKO_TYPE_NUMBER & ~SENKO_TYPE_INTEGER));
      case T_STRING:
        return INT2NUM(SENKO_TYPE_STRING);
      case T_ARRAY:
        return INT2NUM(SENKO_TYPE_ARRAY);
      case T_HASH:
        return INT2NUM(SENKO_TYPE_OBJECT);
      default:
        if (rb_obj_is_kind_of(value, rb_path2class("BigDecimal")) == Qtrue)
            return INT2NUM(senko_integer_number_p(value) ? SENKO_TYPE_INTEGER : (SENKO_TYPE_NUMBER & ~SENKO_TYPE_INTEGER));
        return INT2NUM(0);
    }
}

VALUE
senko_native_string_length(VALUE self, VALUE value)
{
    Check_Type(value, T_STRING);
    ID id_length = rb_intern2("length", 6);
    return rb_funcall(value, id_length, 0);
}

VALUE
senko_native_numeric_lte(VALUE self, VALUE left, VALUE right)
{
    ID id_lte = rb_intern2("<=", 2);
    return RTEST(rb_funcall(left, id_lte, 1, right)) ? Qtrue : Qfalse;
}

VALUE
senko_native_numeric_lt(VALUE self, VALUE left, VALUE right)
{
    ID id_lt = rb_intern2("<", 1);
    return RTEST(rb_funcall(left, id_lt, 1, right)) ? Qtrue : Qfalse;
}

VALUE
senko_native_numeric_gte(VALUE self, VALUE left, VALUE right)
{
    ID id_gte = rb_intern2(">=", 2);
    return RTEST(rb_funcall(left, id_gte, 1, right)) ? Qtrue : Qfalse;
}

VALUE
senko_native_numeric_gt(VALUE self, VALUE left, VALUE right)
{
    ID id_gt = rb_intern2(">", 1);
    return RTEST(rb_funcall(left, id_gt, 1, right)) ? Qtrue : Qfalse;
}

VALUE
senko_native_unique_array_p(VALUE self, VALUE array)
{
    long i, j, length;
    ID id_eq;

    Check_Type(array, T_ARRAY);
    length = RARRAY_LEN(array);
    id_eq = rb_intern2("==", 2);

    for (i = 0; i < length; i++) {
        for (j = i + 1; j < length; j++) {
            if (RTEST(rb_funcall(rb_ary_entry(array, i), id_eq, 1, rb_ary_entry(array, j))))
                return Qfalse;
        }
    }

    return Qtrue;
}
