-- AlterTable
ALTER TABLE "task"
ADD COLUMN     "confirm_by" TEXT,
ADD COLUMN     "confirm_by_date" TIMESTAMP(3);
