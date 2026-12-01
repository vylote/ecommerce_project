import AdminTable from "./components/AdminTable";
import FormInput from "../../shared/ui/FormInput";
import FormSelect from "../../shared/ui/FormSelect";
import Dialog, { DialogActions } from "../../shared/ui/Dialog";
import { useState, useEffect, useRef } from 'react';
import {
  FolderTree, Plus, Edit2, Trash2, Search, RefreshCw, Folder,
  Image as ImageIcon,
  ChevronRight, Layers, X, UploadCloud, Link as LinkIcon
} from 'lucide-react';
import { Link } from 'react-router-dom';
import { useSelector } from 'react-redux';
import toast from 'react-hot-toast';
import api from '../../config/api';
import Pagination from '../../shared/components/Pagination';

const initialCategoryForm = {
  id: null,
  name: '',
  slug: '',
  parentId: '',
  imageUrl: '',
  isActive: true,
};

// Helper lấy URL ảnh hoàn chỉnh cho danh mục (hỗ trợ cả ảnh Cloudinary và ảnh nội bộ backend như automotive.png)
const getCategoryImageUrl = (url) => {
  if (!url) return null;
  if (/^(?:https?:\/\/|data:)/.test(url)) {
    return url;
  }
  const cleanName = url.startsWith('/') ? url.substring(1) : url;
  return `${api.defaults.baseURL}/images/categories/${cleanName}`;
};

// Hàm helper tạo slug từ tên tiếng Việt
const generateSlug = (str) => {
  if (!str) return '';
  return str
    .toLowerCase()
    .normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '')
    .replaceAll('đ', 'd')
    .replace(/[^a-z0-9\s-]/g, '')
    .trim()
    .replace(/\s+/g, '-');
};

export default function CategoryManagementPage() {
  const [categories, setCategories] = useState([]);
  const [loading, setLoading] = useState(true);
  const [reloadVersion, setReloadVersion] = useState(0);
  const [searchKeyword, setSearchKeyword] = useState('');
  const [filterParentId, setFilterParentId] = useState('ALL');

  // Phân trang
  const [currentPage, setCurrentPage] = useState(1);
  const [pageSize, setPageSize] = useState(15);

  // Modal Thêm/Sửa
  const [showModal, setShowModal] = useState(false);
  const [commissionRate, setCommissionRate] = useState('');
  const roles = useSelector((state) => state.auth.user?.roles);
  const permissions = roles?.flatMap((role) => role.permissions ?? []) ?? [];
  const canSetCommissionRate = permissions.some((permission) => permission.name === 'COMMISSION_CONFIG_WRITE');
  const canUpdateCategory = permissions.some((permission) => permission.name === 'CATEGORY_UPDATE');
  const [isEditing, setIsEditing] = useState(false);
  const [uploadingImage, setUploadingImage] = useState(false);
  const fileInputRef = useRef(null);

  const [categoryForm, setCategoryForm] = useState(initialCategoryForm);
  const [saving, setSaving] = useState(false);
  const [pendingStatusIds, setPendingStatusIds] = useState(() => new Set());

  //region Tải danh sách danh mục
  useEffect(() => {
    const controller = new AbortController();

    async function loadCategories() {
      try {
        const res = await api.get('/categories', { signal: controller.signal });
        if (controller.signal.aborted) return;
        const result = res.data?.result;
        const list = Array.isArray(result) ? result : (result?.data || []);
        setCategories(list);
      } catch {
        if (!controller.signal.aborted) toast.error('Không thể tải danh sách ngành hàng');
      } finally {
        if (!controller.signal.aborted) setLoading(false);
      }
    }

    void loadCategories();
    return () => controller.abort();
  }, [reloadVersion]);

  function reloadCategories() {
    setLoading(true);
    setReloadVersion((version) => version + 1);
  }

  //endregion

  //region Form thêm và sửa danh mục
  const handleOpenCreate = () => {
    setIsEditing(false);
    setCommissionRate('');
    setCategoryForm(initialCategoryForm);
    setShowModal(true);
  };

  const handleOpenCreateChild = (parentCat) => {
    setIsEditing(false);
    setCommissionRate('');
    setCategoryForm({ ...initialCategoryForm, parentId: String(parentCat.id) });
    setShowModal(true);
  };

  // TODO CATEGORY_UPDATE: Điền dữ liệu hiện tại khi mở form sửa.
  const handleOpenEdit = (cat) => {
    setIsEditing(true);
    setCategoryForm({
      id: cat.id,
      name: cat.name || '',
      slug: cat.slug || '',
      parentId: cat.parentId ? String(cat.parentId) : '',
      imageUrl: cat.imageUrl || '',
      isActive: cat.isActive !== false,
    });
    setShowModal(true);
  };

  function updateCategoryForm(changes) {
    setCategoryForm((previous) => ({ ...previous, ...changes }));
  }

  // TODO CATEGORY_UPDATE: Giữ slug hiện tại khi đổi tên danh mục.
  const handleNameChange = (event) => {
    const name = event.currentTarget.value;
    updateCategoryForm(isEditing ? { name } : { name, slug: generateSlug(name) });
  };

  // TODO CATEGORY_UPDATE: Tải ảnh và đưa URL trả về vào form.
  const handleFileUpload = async (event) => {
    const input = event.currentTarget;
    const file = input.files?.[0];
    if (!file) return;

    if (!file.type.startsWith('image/')) {
      toast.error('Vui lòng chọn file hình ảnh (PNG, JPG, WebP...)');
      return;
    }

    try {
      setUploadingImage(true);
      const formData = new FormData();
      formData.append('file', file);
      const res = await api.post('/categories/upload-image', formData, {
        headers: { 'Content-Type': 'multipart/form-data' }
      });
      const url = res.data?.result;
      if (typeof url === 'string' && url) {
        updateCategoryForm({ imageUrl: url });
        toast.success('Tải ảnh biểu tượng lên thành công!');
      }
    } catch (err) {
      toast.error(err.response?.data?.message || 'Không thể tải ảnh lên');
    } finally {
      setUploadingImage(false);
      input.value = '';
    }
  };

  // TODO CATEGORY_UPDATE: Kiểm tra dữ liệu và gửi PUT khi đang sửa.
  const handleSaveCategory = async (e) => {
    e.preventDefault();
    if (!categoryForm.name.trim()) {
      toast.error('Tên danh mục không được để trống');
      return;
    }
    if (!categoryForm.slug.trim()) {
      toast.error('Slug không được để trống');
      return;
    }

    try {
      setSaving(true);
      const payload = {
        name: categoryForm.name.trim(),
        slug: categoryForm.slug.trim(),
        parentId: categoryForm.parentId ? Number(categoryForm.parentId) : null,
        imageUrl: categoryForm.imageUrl.trim() || undefined,
        isActive: categoryForm.isActive,
      };

      if (isEditing) {
        await api.put(`/categories/${categoryForm.id}`, payload);
        toast.success('Đã cập nhật danh mục thành công');
      } else {
        const initialRate = canSetCommissionRate && commissionRate !== ''
          ? Number((Number(commissionRate) / 100).toFixed(4))
          : undefined;
        await api.post('/categories', { ...payload, commissionRate: initialRate });
        toast.success('Đã tạo danh mục mới thành công');
      }

      setShowModal(false);
      reloadCategories();
    } catch (error) {
      toast.error(error.response?.data?.message || 'Có lỗi xảy ra khi lưu danh mục');
    } finally {
      setSaving(false);
    }
  };

  //endregion

  //region Thao tác trên bảng
  // TODO CATEGORY_UPDATE: Cập nhật trạng thái bằng công tắc trên bảng.
  async function handleCategoryStatusChange(category, isActive) {
    setPendingStatusIds((previous) => new Set(previous).add(category.id));
    try {
      await api.put(`/categories/${category.id}`, {
        name: category.name,
        slug: category.slug,
        parentId: category.parentId ?? null,
        imageUrl: category.imageUrl ?? null,
        isActive,
      });
      setCategories((previous) => previous.map((item) =>
        item.id === category.id ? { ...item, isActive } : item
      ));
      toast.success(isActive ? 'Đã bật danh mục' : 'Đã tắt danh mục');
    } catch (error) {
      toast.error(error.response?.data?.message || 'Không thể cập nhật trạng thái danh mục');
    } finally {
      setPendingStatusIds((previous) => {
        const next = new Set(previous);
        next.delete(category.id);
        return next;
      });
    }
  }

  const handleDeleteCategory = async (cat) => {
    const hasChildren = categories.some((c) => c.parentId === cat.id);
    if (hasChildren) {
      toast.error('Không thể xóa danh mục này vì đang chứa các danh mục con. Vui lòng chuyển hoặc xóa danh mục con trước.');
      return;
    }

    if (!window.confirm(`Bạn có chắc chắn muốn xóa danh mục "${cat.name}"?`)) {
      return;
    }

    try {
      await api.delete(`/categories/${cat.id}`);
      toast.success('Đã xóa danh mục thành công');
      reloadCategories();
    } catch (error) {
      toast.error(error.response?.data?.message || 'Không thể xóa danh mục này');
    }
  };

  //endregion

  //region Lọc và phân trang
  const catArray = Array.isArray(categories) ? categories : [];
  const parentCategories = catArray.filter((c) => !c.parentId);

  // Lọc danh mục hiển thị
  const filteredCategories = catArray.filter((c) => {
    const matchSearch =
      c.name?.toLowerCase().includes(searchKeyword.toLowerCase()) ||
      c.slug?.toLowerCase().includes(searchKeyword.toLowerCase());

    if (!matchSearch) return false;

    switch (filterParentId) {
      case 'ALL':
        return true;
      case 'ROOT':
        return !c.parentId;
      default:
        return c.parentId === Number(filterParentId);
    }
  });

  const totalItems = filteredCategories.length;
  const totalPages = Math.ceil(totalItems / pageSize) || 1;
  const paginatedCategories = filteredCategories.slice(
    (currentPage - 1) * pageSize,
    currentPage * pageSize
  );

  let tableMessage;
  if (loading) {
    tableMessage = 'Đang tải danh sách danh mục...';
  } else if (filteredCategories.length === 0) {
    tableMessage = 'Không tìm thấy danh mục nào phù hợp.';
  }

  //endregion

  return (
    <div className="space-y-6 animate-fade-in pb-16">
      {/* HEADER TRANG */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4 bg-white p-6 rounded-xl border border-gray-200 shadow-xs">
        <div className="flex items-center gap-3">
          <div className="p-2.5 bg-primary/10 text-secondary rounded-lg">
            <FolderTree size={24} />
          </div>
          <div>
            <h2 className="text-xl font-bold text-gray-800">Quản lý Danh mục Ngành hàng</h2>
            <p className="text-xs text-gray-500 mt-0.5">
              Cấu trúc phân cấp ngành hàng trên sàn, liên kết đặc tả và quản lý hiển thị
            </p>
          </div>
        </div>

        <div className="flex items-center gap-2">
          <button
            onClick={reloadCategories}
            className="btn btn-sm btn-outline border-gray-300 gap-1.5"
            title="Tải lại danh sách"
          >
            <RefreshCw size={15} /> Làm mới
          </button>
          <button
            onClick={handleOpenCreate}
            className="btn btn-sm btn-primary gap-2 px-4 shadow-xs"
          >
            <Plus size={16} /> Thêm Danh mục
          </button>
        </div>
      </div>

      {/* THẺ THỐNG KÊ NHANH */}
      <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
        <div className="bg-white p-4 rounded-xl border border-gray-200 flex items-center justify-between">
          <div>
            <span className="text-xs text-gray-500 font-medium">Tổng danh mục</span>
            <div className="text-2xl font-bold text-gray-800 mt-0.5">{categories.length}</div>
          </div>
          <div className="p-3 bg-primary/10 text-secondary rounded-lg">
            <FolderTree size={20} />
          </div>
        </div>

        <div className="bg-white p-4 rounded-xl border border-gray-200 flex items-center justify-between">
          <div>
            <span className="text-xs text-gray-500 font-medium">Danh mục cấp 1</span>
            <div className="text-2xl font-bold text-secondary mt-0.5">{parentCategories.length}</div>
          </div>
          <div className="p-3 bg-primary/10 text-secondary rounded-lg">
            <Folder size={20} />
          </div>
        </div>

        <div className="bg-white p-4 rounded-xl border border-gray-200 flex items-center justify-between">
          <div>
            <span className="text-xs text-gray-500 font-medium">Danh mục con (Cấp 2+)</span>
            <div className="text-2xl font-bold text-secondary mt-0.5">
              {categories.length - parentCategories.length}
            </div>
          </div>
          <div className="p-3 bg-primary/10 text-secondary rounded-lg">
            <ChevronRight size={20} />
          </div>
        </div>
      </div>

      {/* BỘ LỌC VÀ TÌM KIẾM */}
      <div className="bg-white p-4 rounded-xl border border-gray-200 flex flex-col sm:flex-row items-center justify-between gap-4">
        <div className="flex flex-wrap items-center gap-3 w-full sm:w-auto">
          <div className="relative w-full sm:w-80">
            <Search size={16} className="absolute left-3 top-1/2 -translate-y-1/2 text-gray-400" />
            <FormInput
              type="text"
              placeholder="Tìm theo tên danh mục hoặc slug..."
              value={searchKeyword}
              onChange={(e) => {
                setSearchKeyword(e.target.value);
                setCurrentPage(1);
              }}
              controlSize="sm" className="w-full pl-9 bg-white text-xs"
 />
          </div>

          <FormSelect
            value={filterParentId}
            onChange={(e) => {
              setFilterParentId(e.target.value);
              setCurrentPage(1);
            }}
            controlSize="sm" className="text-xs bg-white"
          >
            <option value="ALL">-- Tất cả cấp độ --</option>
            <option value="ROOT">Chỉ danh mục cấp 1</option>
            {parentCategories.map((p) => (
              <option key={p.id} value={p.id}>
                Nhánh con của: {p.name}
              </option>
            ))}
          </FormSelect>
        </div>

        <span className="text-xs text-gray-500 font-medium shrink-0">
          Hiển thị {filteredCategories.length} / {categories.length} danh mục
        </span>
      </div>

      {/* BẢNG DANH MỤC */}
      <div className="bg-white rounded-xl border border-gray-200 shadow-xs overflow-hidden">
        <div className="overflow-x-auto">
          <AdminTable className="table table-sm table-fixed min-w-[64rem]">
            <colgroup>
              <col className="w-[4%]" />
              <col className="w-[16%]" />
              <col className="w-[13%]" />
              <col className="w-[9%]" />
              <col className="w-[5%]" />
              <col className="w-[7%]" />
              <col className="w-[12%]" />
            </colgroup>
            <thead className="text-gray-600 text-xs uppercase">
              <tr>
                <th>ID</th>
                <th>Tên Danh mục</th>
                <th>Slug URL</th>
                <th>Cấp bậc</th>
                <th>Trạng thái</th>
                <th>Đặc tả chuẩn</th>
                <th>Thao tác</th>
              </tr>
            </thead>
            <tbody className="text-xs">
              {tableMessage ? (
                <tr>
                  <td colSpan={7} className="text-center py-12 text-gray-400">
                    {tableMessage}
                  </td>
                </tr>
              ) : (
                paginatedCategories.map((cat) => {
                  const isParent = !cat.parentId;
                  const parentObj = categories.find((c) => c.id === cat.parentId);
                  const statusPending = pendingStatusIds.has(cat.id);

                  return (
                    <tr key={cat.id} className="hover:bg-gray-50/70">
                      <td className="font-mono text-gray-400 font-bold">{cat.id}</td>
                      <td>
                        <div className="flex items-center gap-3">
                          <div className="w-8 h-8 rounded-lg bg-gray-100 border border-gray-200 flex items-center justify-center shrink-0 overflow-hidden">
                            {cat.imageUrl ? (
                              <img
                                src={getCategoryImageUrl(cat.imageUrl)}
                                alt={cat.name}
                                className="w-full h-full object-cover"
                                onError={(e) => {
                                  e.currentTarget.style.display = 'none';
                                }}
 />
                            ) : (
                              <Folder size={16} className={isParent ? 'text-primary' : 'text-gray-400'} />
                            )}
                          </div>
                          <div className="min-w-0">
                            <div className="break-words font-bold text-gray-800 text-sm">{cat.name}</div>
                            {cat.imageUrl && (
                              <span className="text-[10px] text-gray-400 truncate max-w-xs block">
                                {cat.imageUrl}
                              </span>
                            )}
                          </div>
                        </div>
                      </td>
                      <td>
                        <span
                          className="inline-block max-w-full truncate align-middle font-mono text-[11px] bg-gray-50 px-2 py-0.5 rounded border border-gray-200 text-gray-600"
                          title={`/${cat.slug}`}
                        >
                          /{cat.slug}
                        </span>
                      </td>
                      <td>
                        {isParent ? (
                          <span className="text-secondary font-semibold flex items-center gap-1">
                            <span>●</span> Danh mục cấp 1
                          </span>
                        ) : (
                          <div className="flex items-center gap-1 text-gray-600">
                            <span className="text-gray-400">↳ Con của:</span>
                            <span className="font-semibold text-gray-800">
                              {parentObj?.name || `ID #${cat.parentId}`}
                            </span>
                          </div>
                        )}
                      </td>
                      <td className="text-center">
                        <input
                          type="checkbox"
                          role="switch"
                          aria-label={`Trạng thái hoạt động của ${cat.name}`}
                          aria-busy={statusPending}
                          checked={cat.isActive !== false}
                          disabled={!canUpdateCategory || statusPending}
                          onChange={(event) => {
                            void handleCategoryStatusChange(cat, event.target.checked);
                          }}
                          className="toggle toggle-primary toggle-sm align-middle"
                        />
                      </td>
                      <td className="text-center">
                        <Link
                          to="/admin/specifications"
                          className="btn btn-xs btn-ghost text-secondary hover:bg-primary/10 gap-1"
                          title="Xem đặc tả liên kết với danh mục này"
                        >
                          <Layers size={13} /> Đặc tả
                        </Link>
                      </td>
                      <td>
                        <div className="grid w-full min-w-24 grid-cols-3 items-center gap-1">
                          {isParent && (
                            <button
                              type="button"
                              onClick={() => handleOpenCreateChild(cat)}
                              className="flex w-full justify-center rounded p-1.5 text-secondary transition-colors hover:bg-primary/10"
                              aria-label={`Thêm danh mục con cho ${cat.name}`}
                              title="Thêm danh mục con"
                            >
                              <Plus size={14} />
                            </button>
                          )}
                          <button
                            type="button"
                            onClick={() => handleOpenEdit(cat)}
                            disabled={statusPending}
                            className="col-start-2 flex w-full justify-center rounded p-1.5 text-secondary transition-colors hover:bg-primary/10 disabled:opacity-50"
                            aria-label={`Sửa danh mục ${cat.name}`}
                            title="Sửa danh mục"
                          >
                            <Edit2 size={13} />
                          </button>
                          <button
                            type="button"
                            onClick={() => { void handleDeleteCategory(cat); }}
                            disabled={statusPending}
                            className="col-start-3 flex w-full justify-center rounded p-1.5 text-error transition-colors hover:bg-error/10 disabled:opacity-50"
                            aria-label={`Xóa danh mục ${cat.name}`}
                            title="Xóa danh mục"
                          >
                            <Trash2 size={13} />
                          </button>
                        </div>
                      </td>
                    </tr>
                  );
                })
              )}
            </tbody>
          </AdminTable>
        </div>

        {/* THANH PHÂN TRANG */}
        <div className="border-t border-gray-100 px-4 py-1 bg-gray-50/50">
          <Pagination
            currentPage={currentPage}
            totalPages={totalPages}
            totalItems={totalItems}
            pageSize={pageSize}
            onPageChange={setCurrentPage}
            onPageSizeChange={(newSize) => {
              setPageSize(newSize);
              setCurrentPage(1);
            }}
            pageSizeOptions={[10, 15, 25, 50, 100]}
 />
        </div>
      </div>

      {showModal && (
        <Dialog
          title={isEditing ? 'Cập nhật danh mục' : 'Thêm danh mục'}
          size="xl"
          onClose={() => setShowModal(false)}
          busy={saving || uploadingImage}
          centered
        >
          <form onSubmit={(event) => { void handleSaveCategory(event); }}>
            <div className="grid grid-cols-1 gap-x-4 gap-y-3 px-5 py-4 sm:grid-cols-2 sm:px-6">
              <section aria-labelledby="category-image-heading" className="grid min-w-0 gap-2 sm:col-span-2">
                <h3 id="category-image-heading" className="text-sm font-medium">Ảnh danh mục</h3>
                <div className="flex items-stretch gap-3">
                  <div className="relative grid size-[4.5rem] shrink-0 place-items-center overflow-hidden rounded-lg border border-base-300 bg-base-200">
                    {categoryForm.imageUrl ? (
                      <>
                        <img
                          src={getCategoryImageUrl(categoryForm.imageUrl)}
                          alt="Xem trước ảnh danh mục"
                          className="size-full object-cover"
                        />
                        <button
                          type="button"
                          onClick={() => updateCategoryForm({ imageUrl: '' })}
                          className="absolute right-1 top-1 grid size-5 place-items-center rounded-full bg-base-content/70 text-base-100 hover:bg-error"
                          aria-label="Bỏ ảnh danh mục"
                          title="Bỏ ảnh"
                        >
                          <X size={12} />
                        </button>
                      </>
                    ) : (
                      <ImageIcon size={22} className="text-base-content/50" aria-hidden="true" />
                    )}
                  </div>

                  <input
                    type="file"
                    ref={fileInputRef}
                    onChange={(event) => { void handleFileUpload(event); }}
                    accept="image/*"
                    className="hidden"
                  />
                  <button
                    type="button"
                    onClick={() => fileInputRef.current?.click()}
                    disabled={uploadingImage}
                    className="flex min-w-0 flex-1 items-center justify-center gap-2 rounded-lg border border-dashed border-primary/40 bg-base-200 px-3 text-sm font-medium text-secondary transition-colors hover:border-primary hover:bg-primary/10 focus-visible:outline focus-visible:outline-2 focus-visible:outline-primary disabled:opacity-60"
                  >
                    {uploadingImage ? (
                      <><span className="loading loading-spinner loading-xs" /> Đang tải ảnh</>
                    ) : (
                      <><UploadCloud size={18} className="shrink-0" aria-hidden="true" /> Chọn tệp ảnh</>
                    )}
                  </button>
                </div>

                <div className="relative min-w-0">
                  <LinkIcon size={14} className="pointer-events-none absolute left-2.5 top-1/2 -translate-y-1/2 text-base-content/50" aria-hidden="true" />
                  <FormInput
                    type="text"
                    inputMode="url"
                    aria-label="Đường dẫn ảnh danh mục"
                    value={categoryForm.imageUrl}
                    onChange={(event) => updateCategoryForm({ imageUrl: event.currentTarget.value })}
                    placeholder="Hoặc nhập đường dẫn ảnh"
                    controlSize="sm"
                    className="w-full pl-8 focus:border-primary"
                  />
                </div>
              </section>

              <div className="grid gap-1.5 sm:col-span-2">
                <label htmlFor="category-name" className="text-sm font-medium">
                  Tên danh mục <span className="text-error">*</span>
                </label>
                <FormInput
                  id="category-name"
                  type="text"
                  value={categoryForm.name}
                  onChange={handleNameChange}
                  placeholder="Ví dụ: Thời trang nam"
                  controlSize="sm"
                  className="w-full focus:border-primary"
                  required
                />
              </div>

              <div className="grid min-w-0 content-start gap-1.5">
                <label htmlFor="category-slug" className="text-sm font-medium">
                  Slug URL <span className="text-error">*</span>
                </label>
                <FormInput
                  id="category-slug"
                  type="text"
                  value={categoryForm.slug}
                  onChange={(event) => updateCategoryForm({ slug: event.currentTarget.value })}
                  placeholder="thoi-trang-nam"
                  aria-describedby="category-slug-hint"
                  controlSize="sm"
                  className="w-full font-mono focus:border-primary"
                  required
                />
                <p id="category-slug-hint" className="text-xs text-base-content/70">
                  Viết không dấu, dùng gạch ngang.
                </p>
              </div>

              <div className="grid min-w-0 content-start gap-1.5">
                <label htmlFor="category-parent" className="text-sm font-medium">Danh mục cha</label>
                <FormSelect
                  id="category-parent"
                  value={categoryForm.parentId}
                  onChange={(event) => updateCategoryForm({ parentId: event.currentTarget.value })}
                  controlSize="sm"
                  className="w-full focus:border-primary"
                >
                  <option value="">Danh mục cấp 1</option>
                  {parentCategories
                    .filter((parent) => parent.id !== categoryForm.id)
                    .map((parent) => (
                      <option key={parent.id} value={parent.id}>{parent.name}</option>
                    ))}
                </FormSelect>
              </div>

              {!isEditing && canSetCommissionRate && (
                <div className="grid gap-1.5 sm:col-span-2">
                  <label htmlFor="category-commission-rate" className="text-sm font-medium">
                    Hoa hồng ban đầu (%)
                  </label>
                  <FormInput
                    id="category-commission-rate"
                    type="number"
                    min="0"
                    max="100"
                    step="0.01"
                    value={commissionRate}
                    onChange={(event) => setCommissionRate(event.target.value)}
                    controlSize="sm"
                    className="w-full focus:border-primary sm:w-40"
                    aria-describedby="category-commission-rate-hint"
                  />
                  <p id="category-commission-rate-hint" className="text-xs text-base-content/70">
                    Để trống để dùng mức mặc định của sàn.
                  </p>
                </div>
              )}

              <div className="flex items-center justify-between gap-3 border-t border-base-300 pt-3 sm:col-span-2">
                <div>
                  <label htmlFor="category-active" className="cursor-pointer text-sm font-medium">
                    Trạng thái hoạt động
                  </label>
                  <p id="category-active-description" className="text-xs text-base-content/70">
                    Cho phép người bán chọn danh mục này.
                  </p>
                </div>
                <input
                  id="category-active"
                  type="checkbox"
                  role="switch"
                  aria-describedby="category-active-description"
                  checked={categoryForm.isActive}
                  onChange={(event) => updateCategoryForm({ isActive: event.currentTarget.checked })}
                  className="toggle toggle-primary toggle-sm shrink-0"
                />
              </div>
            </div>

            <DialogActions>
              <button
                type="button"
                onClick={() => setShowModal(false)}
                disabled={saving || uploadingImage}
                className="btn btn-sm btn-ghost"
              >
                Hủy
              </button>
              <button
                type="submit"
                disabled={saving || uploadingImage}
                className="btn btn-sm btn-primary px-5"
              >
                {saving && <span className="loading loading-spinner loading-xs" />}
                Lưu danh mục
              </button>
            </DialogActions>
          </form>
        </Dialog>
      )}
    </div>
  );
}
