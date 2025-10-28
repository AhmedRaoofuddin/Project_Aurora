import React from "react";
import { useField, useFormikContext } from "formik";
import MUTextField from "@material-ui/core/TextField";
import MUCheckbox from "@material-ui/core/Checkbox";
import MUSwitch from "@material-ui/core/Switch";
import MUFormControlLabel from "@material-ui/core/FormControlLabel";
import MUSelect from "@material-ui/core/Select";
import MUMenuItem from "@material-ui/core/MenuItem";

function useSafeField(name?: string) {
  // This custom hook intentionally calls hooks unconditionally and provides safe defaults
  // eslint-disable-next-line react-hooks/rules-of-hooks
  const formik = useFormikContext<any>();
  
  // Always call useField unconditionally (pass empty string if no name)
  // eslint-disable-next-line react-hooks/rules-of-hooks
  const [field, meta] = useField(name || "");
  
  // Provide safe defaults if field is missing
  const safeField = field || { 
    name: name || "", 
    value: "", 
    onChange: () => {}, 
    onBlur: () => {} 
  };
  
  // Ensure onBlur and onChange always exist
  safeField.onBlur = safeField.onBlur || (() => {});
  safeField.onChange = safeField.onChange || (() => {});
  
  const safeMeta = meta || { touched: false, error: undefined };
  
  return { field: safeField, meta: safeMeta };
}

export const TextField: React.FC<any> = ({ name, label, helperText, ...props }) => {
  const { field, meta } = useSafeField(name);
  const error = !!(meta && meta.touched && meta.error);
  return (
    <MUTextField
      {...field} {...props}
      name={name}
      label={label}
      error={error}
      helperText={error ? meta.error : helperText}
      onBlur={field.onBlur}
      onChange={field.onChange}
    />
  );
};

export const Checkbox: React.FC<any> = ({ name, label, ...props }) => {
  const { field } = useSafeField(name);
  const checked = !!field.value;
  return (
    <MUFormControlLabel
      control={<MUCheckbox {...props} name={name} checked={checked} onChange={field.onChange} onBlur={field.onBlur} />}
      label={label}
    />
  );
};

export const Switch: React.FC<any> = ({ name, label, ...props }) => {
  const { field } = useSafeField(name);
  const checked = !!field.value;
  return (
    <MUFormControlLabel
      control={<MUSwitch {...props} name={name} checked={checked} onChange={field.onChange} onBlur={field.onBlur} />}
      label={label}
    />
  );
};

export const Select: React.FC<any> = ({ name, children, ...props }) => {
  const { field } = useSafeField(name);
  return (
    <MUSelect
      {...props}
      name={name}
      value={field.value ?? ""}
      onChange={field.onChange}
      onBlur={field.onBlur}
    >
      {children}
    </MUSelect>
  );
};

export const MenuItem = MUMenuItem;
