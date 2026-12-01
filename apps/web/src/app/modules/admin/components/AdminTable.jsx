export default function AdminTable({ children, className = "", ...props }) {
  const tableClassName = [
    "w-full border-collapse text-left",
    "[&_thead]:bg-base-200 [&_thead_th]:text-center [&_thead_th]:align-middle",
    "[&_th]:border [&_th]:border-base-300 [&_td]:border [&_td]:border-base-300",
    className,
  ].filter(Boolean).join(" ");

  return <table {...props} className={tableClassName}>{children}</table>;
}
